"""Test: nhạc ở node đích — chỉ node đặc biệt (Tổ / lấy rỗng / thả đầy / lấy-thả / cấp hàng) mới có bước nhạc, đặt TRƯỚC bước dừng.
Chạy: PYTHONIOENCODING=utf-8 python test_arrival_music.py"""
from line_agv_plan_builder import (build_line_plan, arrival_music_action, ACTION_WAIT_SYS, ACTION_WAIT_USER, ACTION_WAIT_CHARGE,
                                   ACTION_MUSIC_SUPPLY, ACTION_MUSIC_ARRIVE)

_p = _f = 0


def check(c, m):
    global _p, _f
    if c:
        _p += 1; print("  PASS:", m)
    else:
        _f += 1; print("  FAIL:", m)


pts = {"1": (0, 0), "2": (1, 0), "3": (2, 0)}


def final_steps(dest_cfg, task="delivery"):
    plan = build_line_plan(["1", "2", "3"], pts, task_type=task, node_actions={"3": dest_cfg}, agv_id="AGVT")
    return [s["a"] for s in plan["d"] if str(s["t"]) == "3"]


print("[test] hàm chọn nhạc")
check(arrival_music_action({}, ACTION_WAIT_SYS) is None, "node thường + WAIT_SYS → không nhạc")
check(arrival_music_action({}, ACTION_WAIT_USER) is None, "node thường + WAIT_USER → không nhạc")
check(arrival_music_action({"team": 2}, ACTION_WAIT_USER) == ACTION_MUSIC_ARRIVE, "có Tổ + WAIT_USER → 37")
check(arrival_music_action({"team": 2}, ACTION_WAIT_SYS) == ACTION_MUSIC_ARRIVE, "có Tổ + WAIT_SYS → 37")
check(arrival_music_action({"trailer_empty_staging": "yes"}, ACTION_WAIT_USER) == ACTION_MUSIC_ARRIVE, "lấy hàng rỗng → 37")
check(arrival_music_action({"trailer_staging": "yes"}, ACTION_WAIT_USER) == ACTION_MUSIC_ARRIVE, "thả hàng đầy → 37")
check(arrival_music_action({"trailer_role": "drop"}, ACTION_WAIT_USER) == ACTION_MUSIC_ARRIVE, "trailer_role=drop → 37")
check(arrival_music_action({"trailer_role": "pickup"}, ACTION_WAIT_USER) == ACTION_MUSIC_ARRIVE, "trailer_role=pickup → 37")
check(arrival_music_action({"supply_group": [1], "arrival_action": "wait_sys"}, ACTION_WAIT_SYS) == ACTION_MUSIC_SUPPLY, "điểm cấp hàng WAIT_SYS → 24")
check(arrival_music_action({"supply_group": [1]}, ACTION_WAIT_USER) == ACTION_MUSIC_SUPPLY, "điểm cấp hàng WAIT_USER → 24")
check(arrival_music_action({"team": 2}, ACTION_WAIT_USER, "transit") is None, "đoạn lùi tạm (transit) → không nhạc")
check(arrival_music_action({"team": 2}, ACTION_WAIT_CHARGE, "return_charge") is None, "về trạm sạc → không nhạc")
check(arrival_music_action({"team": 2}, 3) is None, "bước không phải dừng → không nhạc")

print("[test] plan thật: nhạc đứng TRƯỚC bước dừng cùng thẻ")
s = final_steps({"team": 2, "arrival_action": "wait_user"})
check(s[-2:] == [ACTION_MUSIC_ARRIVE, ACTION_WAIT_USER] or s[-2:] == [ACTION_MUSIC_ARRIVE, ACTION_WAIT_USER], f"Tổ + wait_user: {s}")
check(s.index(ACTION_MUSIC_ARRIVE) < s.index(ACTION_WAIT_USER), "37 trước WAIT_USER (đặt sau thì không phát)")
s = final_steps({"supply_group": [2], "arrival_action": "wait_sys"})
check(s[-2:] == [ACTION_MUSIC_SUPPLY, ACTION_WAIT_SYS], f"điểm cấp WAIT_SYS: {s}")
s = final_steps({"trailer_empty_staging": "yes"})
check(s[-2:] == [ACTION_MUSIC_ARRIVE, ACTION_WAIT_USER], f"lấy rỗng (mặc định WAIT_USER): {s}")
s = final_steps({})
check(s == [ACTION_WAIT_SYS] or (ACTION_WAIT_SYS in s and ACTION_MUSIC_ARRIVE not in s and ACTION_MUSIC_SUPPLY not in s), f"node thường: không nhạc: {s}")
s = final_steps({"arrival_action": "wait_user"})
check(ACTION_WAIT_USER in s and ACTION_MUSIC_ARRIVE not in s, f"node thường cấu hình wait_user: không nhạc: {s}")

print()
print(f"KẾT QUẢ: {_p} pass, {_f} fail")
raise SystemExit(1 if _f else 0)
