"""Test: Tiếp tục lệnh dang dở (resume-command) + lệnh dở 'xe đã có hàng' (loaded).
Chạy: PYTHONIOENCODING=utf-8 python test_resume_command.py"""
import asyncio, time

import main as M
import mqtt_client as mc
from task_queue import agv_task_queue as Q, CMD_GO_TO, CMD_GO_CHARGE
from line_agv_handler import line_agv_handler as H, LineAGVRoute
import agv_registry as AR

_p = _f = 0


def check(c, m):
    global _p, _f
    if c:
        _p += 1; print("  PASS:", m)
    else:
        _f += 1; print("  FAIL:", m)


disp = []
Q.dispatch_fn = lambda cmd: (disp.append((cmd.command, cmd.dest_node, cmd.session_id)) or True)
Q._loop = None
Q._db_insert = lambda *a, **k: None
Q._db_update = lambda *a, **k: None
Q._db_set_chain_leg = lambda *a, **k: None

A = "AGVR"


def reset(tag=5, driving=False):
    Q._queues.pop(A, None); Q._running[A] = None; disp.clear()
    st = H.state_store.get_or_create(A)
    st.current_tag = tag; st.driving = driving; st.task_lifecycle = None; st.hook_pending = False
    st.connection_state = "ONLINE"; st.last_update = time.time()
    H._routes.pop(A, None)
    return st


print("[test] không có lệnh nào → báo lỗi rõ ràng")
reset()
try:
    M._resume_agv_command(A); check(False, "phải lỗi")
except ValueError as e:
    check("Không có lệnh dang dở" in str(e), f"lỗi: {e}")

print("[test] xe đang chạy → từ chối")
reset(driving=True)
Q.dispatch_or_queue(A, CMD_GO_TO, "9", None, "S1", "lbl")
try:
    M._resume_agv_command(A); check(False, "phải lỗi")
except ValueError as e:
    check("đang chạy" in str(e), f"lỗi: {e}")

print("[test] đang chờ xác nhận lấy/giao hàng → từ chối")
st = reset(); st.task_lifecycle = "picking"
Q.dispatch_or_queue(A, CMD_GO_TO, "9", None, "S1", "lbl")
try:
    M._resume_agv_command(A); check(False, "phải lỗi")
except ValueError as e:
    check("xác nhận" in str(e), f"lỗi: {e}")

print("[test] lệnh đang chạy dở giữa đường → dựng lại từ vị trí thật, giữ session, giữ lệnh sau")
reset(tag=5)
Q.dispatch_or_queue(A, CMD_GO_TO, "9", None, "S1", "lbl")
Q.dispatch_or_queue(A, CMD_GO_CHARGE, None, None, "S1", "lbl")
disp.clear()
H._routes[A] = LineAGVRoute(full_path=["1", "2", "3"], window_end=1, is_complete=True)
r = M._resume_agv_command(A)
check(r.get("mode") == "rebuild_running" and r.get("from_node") == "5", f"kết quả {r}")
check(disp == [("go_to", "9", "S1")], f"gửi lại go_to 9 cùng session: {disp}")
check([c["command"] for c in Q.get_queue(A)] == ["go_charge"], "go_charge phía sau vẫn còn trong hàng đợi")
check(A not in H._routes, "route cũ đã bỏ")

print("[test] hàng đợi còn nhưng không có lệnh chạy (vd sau lặp off_route) → chạy lệnh đầu")
reset(tag=5)
Q._running[A] = None
from collections import deque
from task_queue import QueuedCommand
Q._queues[A] = deque([QueuedCommand(cmd_id="x1", agv_id=A, command=CMD_GO_TO, dest_node="7", session_id="S2")])
r = M._resume_agv_command(A)
check(r.get("mode") == "start_queue" and disp == [("go_to", "7", "S2")], f"{r} {disp}")

print("[test] xe đã đứng ở đích → báo, không dựng lại")
reset(tag=9)
Q.dispatch_or_queue(A, CMD_GO_TO, "9", None, "S1", "lbl")
try:
    M._resume_agv_command(A); check(False, "phải lỗi")
except ValueError as e:
    check("đã đứng ở đích" in str(e), f"lỗi: {e}")

print("[test] loaded: session đánh dấu, hết hạn dọn, pass-through")
M._mark_loaded_session("L1")
check(M._is_loaded_session("L1") and not M._is_loaded_session("Z") and not M._is_loaded_session(None), "đánh dấu session")

print("[test] dispatch loaded không session → tự sinh session loaded-…")
class Rq:
    agv_id = A; command = "go_to"; dest_node = "9"; start_node = None; session_id = None; session_label = None; loaded = True; mission = None
M._supply_batch.clear()
orig_is_line = AR.agv_registry.is_line
AR.agv_registry.is_line = lambda a: True
orig_all = AR.agv_registry.all_ids
AR.agv_registry.all_ids = lambda: [A]
try:
    res = asyncio.run(M.execute_dispatch(Rq()))
except Exception as e:
    res = {"err": repr(e)}
check(res.get("status") == "collecting", f"vào batch: {res}")
k = [k for k in M._supply_batch if k[0] == A]
check(bool(k) and str(k[0][1]).startswith("loaded-") and M._supply_batch[k[0]].get("loaded") is True,
      f"batch có cờ loaded, session={k[0][1] if k else None}")
AR.agv_registry.is_line = orig_is_line; AR.agv_registry.all_ids = orig_all

print("[test] finalize batch: bình thường có bước lấy hàng, lệnh dở (loaded) thì BỎ bước lấy hàng")
calls = []
Q.dispatch_or_queue = lambda a, c, d, s, sid, lbl: (calls.append((c, d)) or (None, True))
mc.get_agv_runtime_info = lambda a: {"current_node": "4", "resolved_map_id": None, "raw_map": None, "agv_state": {}}
M.map_manager.node_actions = {"20": {"team": 3}, "10": {"arrival_action": "wait_sys", "supply_group": [3]}}
orig_cfg = AR.agv_registry.get_config
AR.agv_registry.get_config = lambda a: {"agv_type": "carry"}
M._supply_batch.clear()
M._supply_batch[(A, "N1")] = {"commands": [("go_to", "20", None), ("go_charge", None, None)], "task": None, "session_label": "x"}
asyncio.run(M._finalize_supply_batch((A, "N1")))
check(calls[:1] == [("go_to", "10")], f"bình thường: ghé điểm cấp 10 trước: {calls}")
calls.clear()
M._supply_batch[(A, "L1")] = {"commands": [("go_to", "20", None), ("go_charge", None, None)], "task": None, "session_label": "x", "loaded": True}
asyncio.run(M._finalize_supply_batch((A, "L1")))
check(calls == [("go_to", "20"), ("go_charge", "no_cargo")], f"lệnh dở: đi thẳng giao rồi về sạc: {calls}")
check(M._is_loaded_session("L1"), "session L1 được đánh dấu pass-through")
AR.agv_registry.get_config = orig_cfg

print("[test] lệnh THANG đang tạm dừng (xe offline lâu / thang reset) → Tiếp tục = bỏ tạm dừng + đặt lại thang")
import elevator_coordinator as _ecm
class _FakeEC:
    def __init__(self): self.paused = {A}; self.resumed = []
    def is_paused(self, a): return a in self.paused
    def resume_agv(self, a): self.paused.discard(a); self.resumed.append(a); return True
_fec = _FakeEC(); _orig_ec = _ecm.elevator_coordinator; _ecm.elevator_coordinator = _fec
_orig_av = mc._line_agv_available
st = reset(tag=5); Q._running[A] = None
mc._line_agv_available = lambda a: False
try:
    M._resume_agv_command(A); check(False, "xe offline phải bị từ chối")
except ValueError as e:
    check("offline" in str(e) and not _fec.resumed, f"offline → từ chối, vẫn tạm dừng: {e}")
mc._line_agv_available = lambda a: True
r = M._resume_agv_command(A)
check(r.get("mode") == "elevator_resume" and _fec.resumed == [A], f"online → resume_agv gọi: {r}")
_ecm.elevator_coordinator = _orig_ec; mc._line_agv_available = _orig_av

print()
print(f"KẾT QUẢ: {_p} pass, {_f} fail")
raise SystemExit(1 if _f else 0)
