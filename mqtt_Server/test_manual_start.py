"""Test: tuỳ chọn xuất phát thủ công (vị trí + hướng đi đầu tiên). Chạy: PYTHONUTF8=1 python test_manual_start.py"""
import os, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from line_agv_handler import line_agv_handler as lah

P = F = 0
def check(n, c, x=None):
    global P, F
    if c: P += 1; print("  PASS", n)
    else: F += 1; print("  FAIL", n, "::", x)

a = "T_MS"
st = lah.state_store.get_or_create(a)
st.current_tag, st.prev_tag, st.last_transit_direction = 7, 5, "bwd"
check("chưa chọn → không có lựa chọn", lah.peek_manual_start(a) is None)
lah.set_manual_start(a, "12", "bwd")
check("đặt lại vị trí", st.current_tag == 12 and st.prev_tag == 0 and st.last_transit_direction == "")
check("peek không tiêu thụ", lah.peek_manual_start(a) == "bwd" and lah.peek_manual_start(a) == "bwd")
check("take trả hướng rồi hết", lah.take_manual_start(a) == "bwd" and lah.take_manual_start(a) is None)
lah.set_manual_start(a, None, "fwd")
check("không chọn node → giữ vị trí", st.current_tag == 12 and lah.take_manual_start(a) == "fwd")
lah.set_manual_start(a, "13", "")
check("chỉ chọn node → hướng '' (tự suy)", lah.take_manual_start(a) == "" and st.current_tag == 13)
lah.set_manual_start(a, None, "bwd")
st.manual_start_at -= lah.MANUAL_START_TTL_S + 1
check("hết hạn → bỏ", lah.peek_manual_start(a) is None)
print(f"KẾT QUẢ: {P} pass, {F} fail")
