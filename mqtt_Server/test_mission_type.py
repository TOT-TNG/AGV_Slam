"""Test: loại lệnh — point (đi từ điểm tới điểm: tới đích là DỪNG) vs delivery (lấy hàng → giao → về thẳng trạm).
Chạy: PYTHONIOENCODING=utf-8 python test_mission_type.py"""
import asyncio, inspect

import main as M
import mqtt_client as mc
from task_queue import agv_task_queue as Q, CMD_GO_TO, CMD_GO_CHARGE, CHARGE_NO_CARGO
import agv_registry as AR

_p = _f = 0


def check(c, m):
    global _p, _f
    if c:
        _p += 1; print("  PASS:", m)
    else:
        _f += 1; print("  FAIL:", m)


A = "AGVM"
Q._db_insert = lambda *a, **k: None
Q._db_update = lambda *a, **k: None
Q._db_set_chain_leg = lambda *a, **k: None
Q._loop = None
Q.dispatch_fn = lambda cmd: True
AR.agv_registry.all_ids = lambda: [A]
AR.agv_registry.is_line = lambda a: True
mc.get_agv_runtime_info = lambda a: {"agv_state": {}, "current_node": "1", "resolved_map_id": "M1"}


class Rq:
    def __init__(self, command="go_to", dest="9", session=None, mission=None, loaded=False):
        self.agv_id = A; self.command = command; self.dest_node = dest; self.start_node = None
        self.session_id = session; self.session_label = "x"; self.cargo = True; self.loaded = loaded; self.mission = mission


def reset():
    Q._queues.pop(A, None); Q._running[A] = None
    M._supply_batch.clear()


print("[test] đi điểm→điểm (không gửi mission, không session): chạy thẳng, session 'pt-', không gom lượt")
reset()
res = asyncio.run(M.execute_dispatch(Rq()))
run = Q.get_running(A)
check(res["status"] == "dispatched", f"dispatch ngay: {res['status']}")
check(run and str(run["session_id"]).startswith("pt-"), f"session mang dấu point: {run and run['session_id']}")
check(not M._supply_batch, "không gom lượt cấp hàng")
check(M._is_point_session(run["session_id"]), "_is_point_session nhận ra")

print("[test] mission=point kèm session của web: giữ nhóm các bước, không gom lượt")
reset()
res = asyncio.run(M.execute_dispatch(Rq(session="abc123", mission="point")))
run = Q.get_running(A)
check(run["session_id"] == "pt-abc123", f"session = pt-<session web>: {run['session_id']}")
res2 = asyncio.run(M.execute_dispatch(Rq(dest="10", session="abc123", mission="point")))
q = Q.get_queue(A)
check(res2["status"] == "queued" and q and q[0]["session_id"] == "pt-abc123", f"bước 2 cùng nhóm: {res2['status']}")
check(not M._supply_batch, "không gom")

print("[test] point: cờ 'xe đã có hàng' bị bỏ qua (không liên quan)")
reset()
asyncio.run(M.execute_dispatch(Rq(mission="point", loaded=True)))
check(not M._is_loaded_session(Q.get_running(A)["session_id"]), "session point không bị coi là 'lệnh dở'")

print("[test] giao hàng (mission=delivery): gom lượt cấp hàng, session không có dấu point")
reset()
res = asyncio.run(M.execute_dispatch(Rq(mission="delivery")))
check(res["status"] == "collecting", f"gom lượt: {res['status']}")
key = next(iter(M._supply_batch), None)
check(key and not M._is_point_session(key[1]) and str(key[1]).startswith("dv-"), f"session delivery tự sinh: {key}")

print("[test] client cũ: có session_id mà không gửi mission → vẫn là giao hàng (như cũ)")
reset()
res = asyncio.run(M.execute_dispatch(Rq(session="old1")))
check(res["status"] == "collecting" and ("%s" % list(M._supply_batch)[0][1]) == "old1", f"{res['status']} {list(M._supply_batch)}")

print("[test] delivery gửi nhầm session có dấu pt- → bỏ dấu, vẫn là giao hàng")
reset()
res = asyncio.run(M.execute_dispatch(Rq(session="pt-zzz", mission="delivery")))
check(res["status"] == "collecting" and list(M._supply_batch)[0][1] == "zzz", f"{list(M._supply_batch)}")

print("[test] lệnh stop/resume không bị đổi session")
reset()
class RqS(Rq):
    pass
r = RqS(command="stop", dest=None); r.session_id = None
try:
    asyncio.run(M.execute_dispatch(r))
except Exception:
    pass
check(r.session_id is None, "stop giữ nguyên")

print("[test] lệnh dở (loaded=True) không gửi mission → là giao hàng, session 'loaded-' (tương thích bản cũ)")
reset()
res = asyncio.run(M.execute_dispatch(Rq(loaded=True)))
k = list(M._supply_batch)
check(res["status"] == "collecting" and k and str(k[0][1]).startswith("loaded-") and M._supply_batch[k[0]].get("loaded") is True, f"{res['status']} {k}")

print("[test] _dispatch_go_to: session point → đi QUA mọi điểm lấy/thả hàng (pass-through)")
src = inspect.getsource(M._dispatch_go_to)
i = src.index("_pass_through_pickups = (")
check("_is_point_session(session_id)" in src[i:i + 700], "biểu thức pass-through có _is_point_session")

print()
print(f"KẾT QUẢ: {_p} pass, {_f} fail")
raise SystemExit(1 if _f else 0)
