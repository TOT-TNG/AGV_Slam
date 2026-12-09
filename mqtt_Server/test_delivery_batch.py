"""Test: lệnh GIAO HÀNG (batch): lấy hàng ở điểm lấy hàng rỗng (cả xe chở) → giao → ghé điểm thả hàng → về trạm.
Chạy: PYTHONIOENCODING=utf-8 python test_delivery_batch.py"""
import asyncio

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


A = "AGVD"
calls = []
Q.dispatch_or_queue = lambda a, c, d, s, sid, lbl: (calls.append((c, d)) or (None, True))
mc.get_agv_runtime_info = lambda a: {"current_node": "1", "resolved_map_id": "M1", "agv_state": {}}
M.map_manager.load_from_db = None
M.app.state.db_pool = None
_resolve_calls = []


async def _empty(map_id, near_node=None, exclude_agv=None):
    return "5"


async def _staging(map_id, near_node=None, exclude_agv=None):
    return "81"


async def _team(map_id, team, agv_type, want_pickup=False):
    _resolve_calls.append((team, want_pickup))
    return "30"


M._find_trailer_empty_staging_node = _empty
M._find_trailer_staging_node = _staging
M._resolve_team_node = _team
M._order_pickups_for_forward_loop = lambda nodes, staging: list(nodes)
orig_cfg = AR.agv_registry.get_config


def run(agv_type, na, cmds, loaded=False, full=False):
    calls.clear(); _resolve_calls.clear()
    M.map_manager.node_actions = na
    AR.agv_registry.get_config = lambda a: {"agv_type": agv_type}
    M.DELIVERY_FULL_PICKUP_ON_RETURN = full
    M._supply_batch.clear()
    batch = {"commands": list(cmds), "task": None, "session_label": "x"}
    if loaded:
        batch["loaded"] = True
    M._supply_batch[(A, "S1")] = batch
    asyncio.run(M._finalize_supply_batch((A, "S1")))
    return list(calls)


DELIVER = [(CMD_GO_TO, "20", None), (CMD_GO_CHARGE, None, None)]

print("[test] xe CHỞ, đích không có điểm cấp riêng: lấy hàng ở điểm lấy rỗng → giao → ghé điểm thả → về trạm")
r = run("carry", {"20": {"team": 3}}, DELIVER)
check(r == [(CMD_GO_TO, "5"), (CMD_GO_TO, "20"), (CMD_GO_TO, "81"), (CMD_GO_CHARGE, None)], f"{r}")

print("[test] xe CHỞ, đích CÓ điểm cấp (supply_group): giữ cách cũ — lấy ở điểm cấp, không thêm điểm lấy rỗng")
na = {"20": {"team": 3}, "10": {"arrival_action": "wait_sys", "supply_group": [3]}}
r = run("carry", na, DELIVER)
check(r[0] == (CMD_GO_TO, "10") and (CMD_GO_TO, "5") not in r and r[-2:] == [(CMD_GO_TO, "81"), (CMD_GO_CHARGE, None)], f"{r}")

print("[test] xe CHỞ, lệnh dở (đã có hàng): không lấy hàng")
r = run("carry", {"20": {"team": 3}}, DELIVER, loaded=True)
check((CMD_GO_TO, "5") not in r and r == [(CMD_GO_TO, "20"), (CMD_GO_TO, "81"), (CMD_GO_CHARGE, None)], f"{r}")

print("[test] xe CHỞ đang đứng sẵn ở điểm lấy rỗng: không đi lại")
mc.get_agv_runtime_info = lambda a: {"current_node": "5", "resolved_map_id": "M1", "agv_state": {}}
r = run("carry", {"20": {"team": 3}}, DELIVER)
check((CMD_GO_TO, "5") not in r, f"{r}")
mc.get_agv_runtime_info = lambda a: {"current_node": "1", "resolved_map_id": "M1", "agv_state": {}}

print("[test] chỉ có go_charge (không giao gì): không lấy hàng, giữ nguyên (cargo do người dùng chọn)")
r = run("carry", {}, [(CMD_GO_CHARGE, None, None)])
check(r == [(CMD_GO_CHARGE, None)], f"{r}")

print("[test] xe rơ-moóc/kéo: lấy rỗng → giao → ghé điểm THẢ hàng (staging) → về trạm (KHÔNG lấy đầy theo Tổ)")
na_t = {"20": {"trailer_role": "drop", "trailer_drop_teams": [3]}}
r = run("tow", na_t, DELIVER)
check(r == [(CMD_GO_TO, "5"), (CMD_GO_TO, "20"), (CMD_GO_TO, "81"), (CMD_GO_CHARGE, None)], f"{r}")
check(not _resolve_calls, f"không tìm điểm lấy đầy: {_resolve_calls}")

print("[test] xe kéo có móc ĐANG NÂNG sẵn (về trạm thẳng nên móc còn nâng): giao hàng VẪN đi lấy hàng rỗng trước")
from line_agv_handler import line_agv_handler as _H
_st = _H.state_store.get_or_create(A)
for hs in ("raised", "lowered", None):
    _st.hook_state = hs
    r = run("tow", na_t, DELIVER)
    check(r == [(CMD_GO_TO, "5"), (CMD_GO_TO, "20"), (CMD_GO_TO, "81"), (CMD_GO_CHARGE, None)], f"hook_state={hs}: {r}")
_st.hook_state = "raised"
r = run("tow", na_t, DELIVER, loaded=True)
check((CMD_GO_TO, "5") not in r, f"tick 'xe đã có hàng' thì bỏ lấy hàng: {r}")

print("[test] bật DELIVERY_FULL_PICKUP_ON_RETURN=1: chu trình cũ (lấy đầy → staging) trở lại")
r = run("tow", na_t, DELIVER, full=True)
check((CMD_GO_TO, "30") in r and (CMD_GO_TO, "81") in r, f"{r}")
check(r[-1] == (CMD_GO_CHARGE, None) and r.count((CMD_GO_TO, "81")) == 1, "staging chỉ ghé 1 lần, rồi về trạm")

print("[test] nhiều Tổ: đi ĐÚNG thứ tự đã chọn, không sắp lại theo khoảng cách")
MANY = [(CMD_GO_TO, "22", None), (CMD_GO_TO, "20", None), (CMD_GO_TO, "21", None), (CMD_GO_CHARGE, None, None)]
for kind, na_m in (("carry", {n: {"team": int(n)} for n in ("20", "21", "22")}),
                   ("tow", {n: {"trailer_role": "drop", "trailer_drop_teams": [int(n)]} for n in ("20", "21", "22")})):
    r = run(kind, na_m, MANY)
    got = [d for c, d in r if d in ("20", "21", "22")]
    check(got == ["22", "20", "21"], f"{kind}: {r}")

print("[test] xe RƠ-MOÓC: giữ như trước — server sắp điểm thả theo đường đi")
_orig_path_order = M._order_by_real_path
M._order_by_real_path = lambda nodes, cur: sorted(nodes)
r = run("trailer", na_m, MANY)
got = [d for c, d in r if d in ("20", "21", "22")]
check(got == ["20", "21", "22"], f"trailer: {r}")
M._order_by_real_path = _orig_path_order

AR.agv_registry.get_config = orig_cfg
print()
print(f"KẾT QUẢ: {_p} pass, {_f} fail")
raise SystemExit(1 if _f else 0)
