"""Test: phiên chạy thử xoá prev_tag để chặng đầu không bị ép lùi. Chạy: PYTHONIOENCODING=utf-8 python test_sim_session_reset.py"""
import simulation_manager as sm
from line_agv_handler import LineAGVState

_p = _f = 0
def check(c, m):
    global _p, _f
    if c: _p += 1; print("  PASS:", m)
    else: _f += 1; print("  FAIL:", m)

st = LineAGVState(agv_id="A") if "agv_id" in LineAGVState.__dataclass_fields__ else LineAGVState()
st.prev_tag = 24; st.current_tag = 23; st.last_transit_direction = "bwd"; st.task_lifecycle = "picking"
sm.reset_session_state(st, "A")
check(st.prev_tag is None, "prev_tag bị xoá")
check(st.current_tag == 23, "vị trí hiện tại giữ nguyên")
check(st.last_transit_direction == "" and st.task_lifecycle is None, "hướng lùi sót lại và lifecycle được xoá")
sm.reset_session_state(None, "A")
check(True, "state=None không lỗi")
print(f"KẾT QUẢ: {_p} pass, {_f} fail")
raise SystemExit(1 if _f else 0)
