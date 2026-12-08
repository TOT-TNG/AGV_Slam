"""Xe KHÔNG có thật trên đường (chỉ còn vị trí cũ trong DB) không được giữ chỗ chặn xe khác (log 2026-12-08: AGV04).
Chạy: PYTHONIOENCODING=utf-8 python test_absent_agv.py"""
import time
import main
from line_agv_handler import line_agv_handler as H, traffic_coordinator as tc

_p = _f = 0
def check(c, m):
    global _p, _f
    if c: _p += 1; print("  PASS:", m)
    else: _f += 1; print("  FAIL:", m)

def held(agv):
    return sorted(n for n, o in tc._node_res.items() if o == agv)

H.override_position("GHOST4", 4)                 # server khởi động: nạp lại last_tag từ DB
st = H.state_store.get("GHOST4")
st.last_update = time.time() - 60                # xe không hề gửi state
main._line_offline_tick(H, "GHOST4", st)
check(not held("GHOST4") and "GHOST4" not in tc._registered, "offline lần đầu: không giữ gì")

# về sau có lệnh / luồng nội bộ đăng ký đường đi cho nó
H.set_route("GHOST4", ["4", "6", "5"], "transit", direction="fwd")
main._line_offline_tick(H, "GHOST4", st)
check(not held("GHOST4") and "GHOST4" not in tc._registered,
      f"đăng ký sau khi đã offline → vẫn bị nhả (giữ={held('GHOST4')}, registered={'GHOST4' in tc._registered})")
check(not st.ghost, "xe chưa từng gửi state không thể thành 'mất tín hiệu khi đang chạy'")

# đăng ký TRƯỚC lượt kiểm tra đầu tiên (trong 20s đầu sau khởi động)
H.override_position("GHOST5", 8)
st5 = H.state_store.get("GHOST5")
H.set_route("GHOST5", ["8", "4", "6"], "transit", direction="fwd")
st5.last_update = time.time() - 60
main._line_offline_tick(H, "GHOST5", st5)
check(not st5.ghost and not held("GHOST5"), f"xe chỉ có vị trí từ DB không giữ chỗ (ghost={st5.ghost} giữ={held('GHOST5')})")

print(f"KẾT QUẢ: {_p} pass, {_f} fail")
raise SystemExit(1 if _f else 0)
