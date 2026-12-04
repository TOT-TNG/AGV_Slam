"""Test: pha HOLDING cho xe vào ngay khi đúng tầng + cửa mở ổn định hold_door_stable_s (không chờ cứng hold_verify_s).
Chạy: PYTHONIOENCODING=utf-8 python test_hold_door_stable.py   (không cần DB / broker)"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))

from elevator_coord.config import ConfigError, default_config
from elevator_coord.ride import EventType
from elevator_coord.sim.world import World

PASS = FAIL = 0


def check(name, cond, extra=None):
    global PASS, FAIL
    if cond:
        PASS += 1
        print(f"  PASS {name}")
    else:
        FAIL += 1
        print(f"  FAIL {name} :: {extra}")


def ride(world, rid_from=1, rid_to=2, flaky=False):
    """Chạy tới BOARD_ALLOWED; trả (thời gian từ lúc vào HOLDING tới BOARD_ALLOWED hoặc None, các pha đã qua)."""
    rid = world.coord.request_ride("A", rid_from, rid_to)
    seen, t_hold, t_hold_wall = [], None, None
    if flaky:
        unit = world.coord.units["ELV01"]
        orig = unit._ms

        def _ms(now):
            ms = orig(now)
            if ms is None or t_hold is None:
                return ms
            # cửa "chập chờn": mất tín hiệu mở 0.3 s mỗi 1.0 s → không bao giờ ổn định 2 s liên tục
            if (now - t_hold) % 1.0 > 0.7:
                import copy
                ms = copy.copy(ms)
                ms.door_open = False
            return ms
        unit._ms = _ms
    for _ in range(int(60 / 0.1)):
        world.step(0.1)
        r = world.coord.get_ride(rid)
        st = r.state.value
        if not seen or seen[-1] != st:
            seen.append(st)
        if st == "HOLDING" and t_hold is None:
            t_hold = world.clock.monotonic(); t_hold_wall = world.clock.wall()
        if world.has(EventType.BOARD_ALLOWED, rid):
            ev = world.find(EventType.BOARD_ALLOWED, rid)[0]
            return (ev.ts - t_hold_wall if t_hold_wall is not None else None), seen
        if r.state.value in ("FAILED", "CANCELLED"):
            break
    return None, seen


print("1) Cảm biến cửa hợp lệ: cho xe vào sau ~hold_door_stable_s (2 s), không chờ đủ 10 s")
w = World(default_config(), start_floor=1).start()
dt, seen = ride(w)
check("BOARD_ALLOWED được phát", dt is not None, seen)
check("từ lúc giữ cửa tới BOARD_ALLOWED < 6 s (cũ ≥ 10 s)", dt is not None and dt < 6.0, dt)

print("2) hold_door_stable_s = 0 (tắt): giữ hành vi cũ, chờ đủ hold_verify_s")
w = World(default_config(hold_door_stable_s=0), start_floor=1).start()
dt, seen = ride(w)
check("chờ ≥ 10 s như cũ", dt is not None and dt >= 10.0, dt)

print("3) KHÔNG có cảm biến cửa hợp lệ: chờ cố định hold_verify_s")
w = World(default_config(), start_floor=1, door_sensor_valid=False).start()
dt, seen = ride(w)
check("chờ ≥ 10 s (không có cảm biến thì không rút ngắn)", dt is not None and dt >= 10.0, dt)

print("4) Cửa chập chờn (không ổn định 2 s liên tục): không cho vào sớm, quá hold_verify_s thì khắc phục")
w = World(default_config(), start_floor=1).start()
dt, seen = ride(w, flaky=True)
check("không được vào trước khi hết hold_verify_s", dt is None or dt >= 10.0, dt)
check("đã đi qua RECOVER_BOARD (khắc phục) vì cửa không ổn định", "RECOVER_BOARD" in seen, seen)

print("5) Cấu hình timing nhận hold_door_stable_s, từ chối giá trị âm")
c = default_config(hold_door_stable_s=3.5)
check("đọc được từ timing", c.elevators[0].timing.hold_door_stable_s == 3.5)
try:
    default_config(hold_door_stable_s=-1)
    check("từ chối âm", False)
except ConfigError:
    check("từ chối âm", True)

print("6) Master rớt mạng 45 s ngay trong pha HOLDING: KHÔNG fail master_offline (dung sai như BOARDING, < boarding_offline_s)")
w = World(default_config(hold_door_stable_s=0, hold_verify_s=2.0), start_floor=1).start()
rid = w.coord.request_ride("A", 1, 2)
w.run_until(lambda: w.coord.get_ride(rid).state.value == "HOLDING", 60)
w.master.net_down()
w.run(45)
st = w.coord.get_ride(rid).state.value
check("sau 45 s offline ride chưa FAILED", st != "FAILED", st)
w.master.net_up()
w.run(30)
st2 = w.coord.get_ride(rid).state.value
check("Master online lại thì ride tiếp tục (không FAILED)", st2 != "FAILED", st2)

print()
print(f"KẾT QUẢ: {PASS} pass, {FAIL} fail")
raise SystemExit(1 if FAIL else 0)
