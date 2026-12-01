"""Test: xe đang 'Chạy thử nghiệm' bỏ qua nâng móc/điểm lấy hàng. Chạy: PYTHONIOENCODING=utf-8 python test_sim_pass_through.py"""
import simulation_manager as sm
import agv_registry as AR
from line_agv_handler import line_agv_handler as H, LineAGVRoute

_p = _f = 0
def check(c, m):
    global _p, _f
    if c: _p += 1; print("  PASS:", m)
    else: _f += 1; print("  FAIL:", m)

check(H._is_sim_run("S1") is False, "xe không chạy thử → không bỏ qua")
sm._sim_active_agvs.add("S1")
check(H._is_sim_run("S1") is True, "xe đang chạy thử → bỏ qua")

AR.agv_registry.get_config = lambda a: {"agv_type": "tow"}
sent = []
H._send_hook_action_delayed = lambda *a, **k: sent.append(a)
H._is_tow_pickup_target = lambda agv, tag: True
st = H.state_store.get_or_create("S1")
H._routes["S1"] = LineAGVRoute(full_path=["5", "6"], window_end=1, is_complete=True)
H._maybe_preraise_tow_hook("S1", "5", st)
check(not sent, "chạy thử: KHÔNG nâng móc trước điểm lấy hàng")
sm._sim_active_agvs.discard("S1")
H._maybe_preraise_tow_hook("S1", "5", st)
check(len(sent) == 1, "ngoài chạy thử: vẫn nâng móc như cũ (đối chứng)")
print(f"KẾT QUẢ: {_p} pass, {_f} fail")
raise SystemExit(1 if _f else 0)
