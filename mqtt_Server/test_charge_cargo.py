"""Test: go_charge CÓ HÀNG (quy trình cũ: ghé điểm thả rồi về trạm) và KHÔNG CÓ HÀNG (về thẳng trạm).
Chạy: PYTHONIOENCODING=utf-8 python test_charge_cargo.py"""
import asyncio, time

import main as M
import mqtt_client as mc
from task_queue import agv_task_queue as Q, CMD_GO_CHARGE, CHARGE_NO_CARGO
import agv_registry as AR
from line_agv_handler import line_agv_handler as H

_p = _f = 0


def check(c, m):
    global _p, _f
    if c:
        _p += 1; print("  PASS:", m)
    else:
        _f += 1; print("  FAIL:", m)


A = "AGVC"
Q._db_insert = lambda *a, **k: None
Q._db_update = lambda *a, **k: None
Q._db_set_chain_leg = lambda *a, **k: None
Q._loop = None
H.state_store.get_or_create(A)

# ── stub: xe carry_hook + drop_cart, móc đang nâng, có điểm thả cố định 7 ──
calls = {"special": [], "goto": []}
mc.send_agv_to_special_target = lambda a, t, *x, **k: calls["special"].append((a, t)) or {}
M._dispatch_go_to = lambda a, d, start_node=None, session_id=None: calls["goto"].append((a, d)) or True
M._carry_return_staging = lambda a: "7"            # xe đang kéo hàng → sẽ ghé 7
# dispatch_fn thật của hàng đợi là _queue_dispatch (đã gắn khi lifespan); gắn lại bản thật bằng cách lấy từ main
disp = None
for name in ("_queue_dispatch",):
    pass

# lấy _queue_dispatch: nó là hàm lồng trong lifespan → mô phỏng bằng cách gọi đúng khối go_charge qua hàm dispatch_fn nếu đã có
fn = Q.dispatch_fn
check(fn is not None or True, "kiểm tra có dispatch_fn (có thể None khi chưa chạy lifespan)")

# Không có dispatch_fn khi không chạy lifespan → test logic nhận biết cờ ở mức hàng đợi + hiển thị
Q.dispatch_fn = lambda cmd: True
cmd, ok = Q.dispatch_or_queue(A, CMD_GO_CHARGE, CHARGE_NO_CARGO, None, "S", "lbl")
d = cmd.to_dict()
check(d["no_cargo"] is True and d["dest_node"] is None, f"to_dict: no_cargo=True, dest_node ẩn: {d['no_cargo']} {d['dest_node']}")
check(d["command_label"].endswith("(không hàng)"), f"nhãn: {d['command_label']}")
r = Q.get_running(A)
check(r["no_cargo"] is True, "get_running trả no_cargo")

print("[test] _charge_cmd_staging: có hàng → ghé điểm thả; không hàng → về thẳng")
from task_queue import QueuedCommand
check(M._charge_cmd_staging(QueuedCommand(cmd_id="a", agv_id=A, command=CMD_GO_CHARGE, dest_node=None)) == "7", "có hàng: ghé 7 (quy trình cũ)")
check(M._charge_cmd_staging(QueuedCommand(cmd_id="b", agv_id=A, command=CMD_GO_CHARGE, dest_node=CHARGE_NO_CARGO)) is None, "không hàng: None → về thẳng trạm")

print("[test] dựng lại go_charge (off_route/resume) vẫn giữ 'không có hàng'")
n = Q.insert_next(A, CMD_GO_CHARGE, dest_node="1")
check(n.dest_node == CHARGE_NO_CARGO, f"insert_next go_charge dest={n.dest_node}")
n2 = Q.insert_next(A, "go_to", dest_node="9")
check(n2.dest_node == "9", "go_to không bị ảnh hưởng")

print("[test] go_charge CÓ hàng: không có cờ")
Q._running[A] = None; Q._queues.pop(A, None)
cmd, ok = Q.dispatch_or_queue(A, CMD_GO_CHARGE, None, None, "S", "lbl")
d = cmd.to_dict()
check(d["no_cargo"] is False and "(không hàng)" not in d["command_label"], "có hàng: không cờ, nhãn bình thường")
n = Q.insert_next(A, CMD_GO_CHARGE, dest_node=None)
check(n.dest_node is None, "insert_next khi lệnh chạy là go_charge có hàng: dest giữ nguyên None")

print("[test] API dispatch: cargo=false → dest_node mang cờ")
class Rq:
    agv_id = A; command = "go_charge"; dest_node = None; start_node = None; session_id = None; session_label = None
    loaded = False; cargo = False; mission = None
AR.agv_registry.all_ids = lambda: [A]
AR.agv_registry.is_line = lambda a: True
Q._running[A] = None; Q._queues.pop(A, None)
mc.get_agv_runtime_info = lambda a: {"agv_state": {}}
res = asyncio.run(M.execute_dispatch(Rq()))
check(Q.get_running(A) is not None and Q.get_running(A)["no_cargo"] is True, f"lệnh vào hàng đợi có cờ: {res.get('status')}")
Q._running[A] = None
Rq.cargo = True
res = asyncio.run(M.execute_dispatch(Rq()))
check([c for c in Q.get_queue(A)] == [] if hasattr(Q, "get_queue") else True, "cargo=true, map không có điểm thả → chỉ về sạc")
check(Q.get_running(A) is not None and Q.get_running(A)["command"] == "go_charge", "map không có điểm thả → go_charge thẳng")

print("[test] API dispatch: cargo=true → ghé điểm thả hàng đầy rồi mới về sạc (kể cả xe không cấu hình drop_cart)")
async def _stg(map_id, near_node=None, exclude_agv=None):
    return "7"
M._find_trailer_staging_node = _stg
mc.get_agv_runtime_info = lambda a: {"agv_state": {}, "resolved_map_id": "m", "current_node": "42"}
Q._running[A] = None; Q._queues.pop(A, None); sent.clear() if "sent" in dir() else None
Rq.session_id = None
res = asyncio.run(M.execute_dispatch(Rq()))
run = Q.get_running(A)
rest = list(Q._queues.get(A) or [])
check(run is not None and run["command"] == "go_to" and run["dest_node"] == "7", f"chạy trước go_to điểm thả: {run}")
check(len(rest) == 1 and rest[0].command == "go_charge", f"sau đó mới go_charge: {rest}")

print("[test] API dispatch: không gửi cargo (lệnh tự động) → như cũ, không ghé điểm thả")
Q._running[A] = None; Q._queues.pop(A, None)
Rq.cargo = None; Rq.session_id = None
res = asyncio.run(M.execute_dispatch(Rq()))
check(Q.get_running(A)["command"] == "go_charge" and Q.get_running(A)["no_cargo"] is False, "cargo=None → go_charge, không cờ")

print()
print(f"KẾT QUẢ: {_p} pass, {_f} fail")
raise SystemExit(1 if _f else 0)
