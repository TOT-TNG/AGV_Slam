"""Test: xe quay/đổi sang LÙI (DIR_BWD) tại node có cấu hình tắt LIDAR → LIDAR_OFF phải được gửi LẠI sau DIR_BWD (lidar chiều lùi).
Chạy: PYTHONIOENCODING=utf-8 python test_lidar_after_bwd.py"""
from line_agv_plan_builder import (build_line_plan, ACTION_LIDAR_OFF, ACTION_LIDAR_ON, ACTION_DIR_BWD, ACTION_RUN,
                                   ACTION_TURN_R, ACTION_TURN_L)

_p = _f = 0


def check(c, m):
    global _p, _f
    if c:
        _p += 1; print("  PASS:", m)
    else:
        _f += 1; print("  FAIL:", m)


# 6-5-4-3-2 thẳng hàng rồi 2→1 rẽ (xe vào trạm 1 bằng cách LÙI)
pts = {"6": (0, 0), "5": (1, 0), "4": (2, 0), "3": (3, 0), "2": (4, 0), "1": (4, -1)}
CH = {"locationType": "CHARGER", "arrival_action": "wait_charge", "approach_dir": "bwd"}


def seq(steps, tag):
    return [(s["a"]) for s in steps if str(s["t"]) == tag]


def after(lst, a, b):
    """True nếu có b nằm SAU a trong lst (a xuất hiện trước)."""
    return a in lst and b in lst[lst.index(a) + 1:]


print("[test] node trước đích có lidar_off=yes + rẽ + lùi vào trạm → LIDAR_OFF sau DIR_BWD, trước RUN")
na = {"1": CH, "2": {"lidar_off": "yes"}}
plan = build_line_plan(["6", "5", "4", "3", "2", "1"], pts, task_type="return_charge", node_actions=na, agv_id="AGVT")
s2 = seq(plan["d"], "2")
print("   node 2:", s2)
check(ACTION_DIR_BWD in s2, "có DIR_BWD tại node 2")
i_bwd = s2.index(ACTION_DIR_BWD)
check(ACTION_LIDAR_OFF in s2[i_bwd + 1:s2.index(ACTION_RUN, i_bwd)], "LIDAR_OFF nằm giữa DIR_BWD và RUN")

print("[test] node KHÔNG cấu hình tắt lidar → không thêm LIDAR_OFF sau DIR_BWD (giữ hành vi cũ)")
na2 = {"1": CH}
plan = build_line_plan(["6", "5", "4", "3", "2", "1"], pts, task_type="return_charge", node_actions=na2, agv_id="AGVT")
s2 = seq(plan["d"], "2")
print("   node 2:", s2)
i_bwd = s2.index(ACTION_DIR_BWD)
check(ACTION_LIDAR_OFF not in s2[i_bwd + 1:], "không có LIDAR_OFF sau DIR_BWD")

print("[test] đường thẳng tới node trước đích có lidar_off=yes (không rẽ) → tắt lidar trước và sau DIR_BWD")
pts2 = {"6": (0, 0), "5": (1, 0), "4": (2, 0), "3": (3, 0), "2": (4, 0), "1": (5, 0)}
na3 = {"1": CH, "2": {"lidar_off": "yes"}}
plan = build_line_plan(["6", "5", "4", "3", "2", "1"], pts2, task_type="return_charge", node_actions=na3, agv_id="AGVT")
s2 = seq(plan["d"], "2")
print("   node 2:", s2)
if ACTION_DIR_BWD in s2:
    i_bwd = s2.index(ACTION_DIR_BWD)
    check(ACTION_LIDAR_OFF in s2[i_bwd + 1:], "LIDAR_OFF sau DIR_BWD")
    check(ACTION_LIDAR_OFF in s2[:i_bwd], "LIDAR_OFF trước đó cũng có")
else:
    check(False, "không có DIR_BWD (kiểm tra can_reverse/approach_dir)")

print()
print(f"KẾT QUẢ: {_p} pass, {_f} fail")
raise SystemExit(1 if _f else 0)
