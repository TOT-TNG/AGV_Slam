"""Test: log tầng/cửa master báo + chân cảm biến, chỉ khi ĐỔI, có nhận xét khi mâu thuẫn.
Chạy: PYTHONIOENCODING=utf-8 python test_uelev_master_log.py"""
import io, json, sys, time, types
from contextlib import redirect_stdout

sys.modules["mqtt_client"] = types.SimpleNamespace(client=types.SimpleNamespace(publish=lambda *a, **k: types.SimpleNamespace(rc=0)))
import uelev_console as U
from elevator_coord import protocol as P

_p = _f = 0


def check(m, c):
    global _p, _f
    if c:
        _p += 1; print("  PASS:", m)
    else:
        _f += 1; print("  FAIL:", m)


def msg(floor, door, valid, sensors):
    h = P.build_header(1, time.time(), "tngfh", "ELV01", "master")
    st = P.MasterState(floor=floor, door_open=door, door_sensor_valid=valid, sensors=sensors)
    return P.build_master_state(h, st).encode()


hub = U.UelevHub()
hub.on_message("uelev/v2/tngfh/ELV01/master/connection", json.dumps({"connectionState": "ONLINE"}).encode())


def feed(*a):
    buf = io.StringIO()
    with redirect_stdout(buf):
        hub.on_message("uelev/v2/tngfh/ELV01/master/state", msg(*a))
    return buf.getvalue()


o = feed(None, None, False, {"x4": 1, "x5": 0, "x6": 1, "x7": 1})
check("cabin ở tầng 1 (X5=0) mà master báo tầng None → có nhận xét mâu thuẫn", "chân báo cabin ở tầng 1" in o and "tầng=None" in o)
o2 = feed(None, None, False, {"x4": 1, "x5": 0, "x6": 1, "x7": 1})
check("giá trị không đổi → không in lại", "tầng=" not in o2)
o3 = feed(1, True, True, {"x4": 0, "x5": 0, "x6": 1, "x7": 1})
check("master báo đúng (tầng 1, cửa mở, X4=0, X5=0) → in dòng, KHÔNG có nhận xét", "tầng=1" in o3 and "⚠" not in o3)
o4 = feed(1, False, True, {"x4": 0, "x5": 0, "x6": 1, "x7": 1})
check("X4=0 (cửa mở) mà doorOpen=False → nhận xét", "X4=0 (cửa MỞ)" in o4)
o5 = feed(1, True, True, {"x4": 1, "x5": 0, "x6": 1, "x7": 1})
check("X4=1 (cửa đóng) mà doorOpen=True → nhận xét", "X4=1 (cửa ĐÓNG)" in o5)
print()
print(f"KẾT QUẢ: {_p} pass, {_f} fail")
raise SystemExit(1 if _f else 0)
