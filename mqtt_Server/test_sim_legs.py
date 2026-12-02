"""Test: chạy thử nghiệm gửi 1 lệnh cho cả chiều đi (không dừng ở node giữa). Chạy: PYTHONIOENCODING=utf-8 python test_sim_legs.py"""
import asyncio
import networkx as nx
import simulation_manager as sm
from line_agv_handler import line_agv_handler as H

_p = _f = 0
def check(c, m):
    global _p, _f
    if c: _p += 1; print("  PASS:", m)
    else: _f += 1; print("  FAIL:", m)

route = ["23", "24", "25", "26", "28", "29"]
print("[test] các chặng của 1 vòng")
for t in ("pingpong", "loop"):
    s = sm.create_session("L1", route, t, 1, 0)
    legs = s.cycle_legs()
    check(sum(n for _, _, n in legs) == len(s.full_sequence), f"{t}: tổng số bước các chặng = {len(s.full_sequence)}")
    sm.remove_session(s.session_id)
s = sm.create_session("L1", route, "pingpong", 1, 0)
check([d for d, _, _ in s.cycle_legs()] == ["23", "29", "23"], "pingpong: tới đầu → tới cuối → về đầu")
check(s.cycle_legs()[1][1] == ["24", "25", "26", "28"] and s.cycle_legs()[2][1] == ["28", "26", "25", "24"], "node trung gian đúng thứ tự cả 2 chiều")
sm.remove_session(s.session_id)

print("[test] build_path_via")
g = nx.Graph()
for a, b in zip(route, route[1:]):
    g.add_edge(a, b, weight=1.0)
g.add_edge("24", "40", weight=1.0); g.add_edge("40", "26", weight=0.5)      # đường tắt 24→40→26 ngắn hơn 24→25→26
check(sm.build_path_via(g, "23", ["24", "25", "26", "28"], "29") == route, "đi đúng các node đã chọn dù có đường tắt")
check(sm.build_path_via(g, "26", ["24", "25", "26", "28"], "29") == ["26", "28", "29"], "xe đã ở giữa: bỏ các node đã qua")
check(sm.build_path_via(g, "29", ["28", "26", "25", "24"], "23") == list(reversed(route)), "chiều về")
check(sm.build_path_via(g, "23", ["99"], "29") is not None, "node trung gian không có trong graph → bỏ qua, vẫn có đường")

print("[test] chạy thật phiên: mỗi chiều đi đúng 1 lệnh tới node cuối")
dispatched = []
st = H.state_store.get_or_create("L1")
st.current_tag = 23; st.prev_tag = 24; st.connection_state = "ONLINE"

def fake_dispatch(q, agv, cmd, dest, sid, label):
    dispatched.append((dest, list(sm._sim_via.get(agv, []))))
    st.current_tag = int(dest) if str(dest).isdigit() else dest
    st.task_lifecycle = "picking"
    return None, True
sm._sim_dispatch = fake_dispatch
s = sm.create_session("L1", route, "pingpong", 2, 0)
asyncio.run(asyncio.wait_for(sm.run_session(s), 60))
dests = [d for d, _ in dispatched]
check(dests == ["29", "23", "29", "23"], f"2 vòng ping-pong = 4 lệnh (không có lệnh cho node giữa): {dests}")
check(dispatched[0][1] == ["24", "25", "26", "28"], "lệnh đầu mang đúng danh sách node trung gian")
check(s.status == "completed" and s.current_cycle == 2, f"phiên hoàn tất {s.current_cycle} vòng, status={s.status}")
check("L1" not in sm._sim_via, "dọn danh sách node trung gian khi kết thúc")
print(f"KẾT QUẢ: {_p} pass, {_f} fail")
raise SystemExit(1 if _f else 0)
