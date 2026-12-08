"""Dựng lại lỗi đi sai đường trong log 2026-12-08 (AGV05).
Chạy: PYTHONIOENCODING=utf-8 python test_wrong_route.py"""
import json, threading, time
import mqtt_client as mc
from line_agv_handler import line_agv_handler as H
from line_agv_plan_builder import _resolve_turn, ACTION_TURN_L, ACTION_TURN_R

_p = _f = 0
def check(c, m):
    global _p, _f
    if c: _p += 1; print("  PASS:", m)
    else: _f += 1; print("  FAIL:", m)

# turn_map node 5 đúng như log: KHÔNG có cặp 31→1, chỉ có 1→31
NA = {"5": {"turn_map": {"1_6_fwd": "left", "6_1_bwd": "right", "6_1_fwd": "right", "1_31_fwd": "straight",
                         "31_6_bwd": "right", "31_6_fwd": "right", "6_31_bwd": "left", "6_31_fwd": "left"}}}
# toạ độ lệch khiến suy đoán theo hình học ra "rẽ phải" cho 31→5→1
PTS = {"31": (0, 0), "5": (100, 0), "1": (100, 100), "6": (100, -100)}
act, src = _resolve_turn("5", "31", "1", PTS, NA, "bwd")
check(act is None, f"31→5→1 đi THẲNG theo chiều ngược của 1→31 (được {act}, {src})")
check(_resolve_turn("5", "6", "1", PTS, NA, "bwd")[0] == ACTION_TURN_R, "cặp đã khai (6→1) giữ nguyên: rẽ phải")
check(_resolve_turn("5", "1", "6", PTS, NA, "fwd")[0] == ACTION_TURN_L, "cặp đã khai (1→6) giữ nguyên: rẽ trái")

# Xe đi lạc giữa route (5→6 đang chạy LÙI) phải nhớ chiều lùi → quay lại 5 sẽ là TIẾN
def state_msg(tag, driving):
    return json.dumps({"lastNodeId": str(tag), "driving": driving, "operatingMode": "AUTOMATIC"})
agv = "TWR1"
st = H.state_store.get_or_create(agv)
for d, want in ((8, "bwd"), (7, "fwd")):
    st.current_tag, st.prev_tag, st.driving, st.last_transit_direction = 5, 31, True, ""
    H.record_sent_cmd(agv, "x", {"c": "plan", "id": "x", "d": [{"t": 5, "a": d, "v": 0}, {"t": 5, "a": 3, "v": 0},
                                                               {"t": 1, "a": 1, "v": 0}]})
    H._on_state(agv, state_msg(6, False))
    check(st.current_tag == 6 and st.last_transit_direction == want,
          f"đổi thẻ 5→6 theo plan a={d} → nhớ chiều {want} (được tag={st.current_tag} dir={st.last_transit_direction!r})")

# Hủy lệnh trong lúc đang chờ xe khác nhường → vòng Về trạm KHÔNG được gửi gì nữa
sent = []
mc.send_line_command = lambda a, c, **k: sent.append(c)
mc.send_agv_to_special_target = lambda *a, **k: sent.append("go_charge")
mc.LOCATE_DEPARTURE_CLEAR_MAX_SEC = 3.0
import networkx as nx
g = nx.Graph([("6", "5"), ("5", "1")])
mc.map_manager.graph = mc.map_manager.line_graph = g
mc.map_manager.node_actions = {}
st.current_tag = 6
other = H.state_store.get_or_create("TWR2"); other.current_tag = 5      # đứng ở thẻ kế
other.connection_state = "ONLINE"; other.last_update = time.time()
st.locate_then_charge_seq += 1
t = threading.Thread(target=mc._locate_then_charge_worker, args=(agv, 70, st.locate_then_charge_seq, 6), daemon=True)
t.start()
time.sleep(0.5)
st.locate_then_charge_seq += 1        # người dùng bấm hủy
t.join(8)
check(not t.is_alive() and not sent, f"đã hủy → không gửi run/plan/deba (đã gửi: {sent})")

print(f"KẾT QUẢ: {_p} pass, {_f} fail")
raise SystemExit(1 if _f else 0)
