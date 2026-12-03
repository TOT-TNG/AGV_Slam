"""Test: kế hoạch gửi tiếp LÙI vào trạm (sau WAIT_SYS giữa chừng) phải có LIDAR_OFF khi node/cạnh cấu hình tắt LIDAR.
Chạy: PYTHONIOENCODING=utf-8 python test_reverse_charger_lidar.py"""
import mqtt_client as mc
from line_agv_handler import line_agv_handler as H, LineAGVRoute
from line_agv_plan_builder import ACTION_DIR_BWD, ACTION_RUN, ACTION_LIDAR_OFF, ACTION_WAIT_CHARGE

_p = _f = 0


def check(c, m):
    global _p, _f
    if c:
        _p += 1; print("  PASS:", m)
    else:
        _f += 1; print("  FAIL:", m)


sent = []
H.send_window_fn = lambda agv, plan: sent.append(plan)


def run(node_actions, roads):
    mc.map_manager.node_actions = node_actions
    mc.map_manager.roads = roads
    sent.clear()
    route = LineAGVRoute(full_path=["6", "5", "1"], window_end=2, is_complete=True)
    H._send_reverse_into_charger("AGVT", route, "5", "1")
    return [s["a"] for s in sent[-1]["d"]]


print("[test] node 5 tắt LIDAR → LIDAR_OFF giữa DIR_BWD và RUN")
a = run({"5": {"lidar_off": "yes"}}, [])
check(a == [ACTION_DIR_BWD, ACTION_LIDAR_OFF, ACTION_RUN, ACTION_WAIT_CHARGE], f"{a}")

print("[test] chỉ cạnh 5→1 tắt cả 2 chiều")
a = run({}, [{"id_source": "5", "id_dest": "1", "lidar_off_dir": "both"}])
check(a == [ACTION_DIR_BWD, ACTION_LIDAR_OFF, ACTION_RUN, ACTION_WAIT_CHARGE], f"{a}")

print("[test] cạnh tắt chiều lùi")
a = run({}, [{"id_source": "5", "id_dest": "1", "lidar_off_dir": "bwd"}])
check(ACTION_LIDAR_OFF in a, f"{a}")

print("[test] cạnh chỉ tắt chiều tiến → xe đang lùi nên KHÔNG thêm")
a = run({}, [{"id_source": "5", "id_dest": "1", "lidar_off_dir": "fwd"}])
check(a == [ACTION_DIR_BWD, ACTION_RUN, ACTION_WAIT_CHARGE], f"{a}")

print("[test] không cấu hình gì → giữ nguyên như cũ")
a = run({"5": {}}, [])
check(a == [ACTION_DIR_BWD, ACTION_RUN, ACTION_WAIT_CHARGE], f"{a}")

print()
print(f"KẾT QUẢ: {_p} pass, {_f} fail")
raise SystemExit(1 if _f else 0)
