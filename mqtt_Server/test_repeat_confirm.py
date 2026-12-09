"""arrived_wait_user phát lại ngay tại điểm vừa xác nhận phải bị bỏ qua (log 2026-12-09, Tổ 104).
Chạy: python test_repeat_confirm.py"""
import time

import line_agv_handler as lah
from task_queue import agv_task_queue

PASS = FAIL = 0


def check(name, cond):
    global PASS, FAIL
    PASS, FAIL = PASS + bool(cond), FAIL + (not cond)
    print(f"  {'PASS' if cond else 'FAIL'} {name}")


class Cmd:
    def __init__(self, dest):
        self.command, self.dest_node = "go_to", dest


h, st = lah.line_agv_handler, lah.LineAGVState.__new__(lah.LineAGVState)
st.current_tag, st.confirmed_tag, st.confirmed_at = 104, None, 0.0
check("lần đầu tới điểm: nhận", not h._is_repeat_wait_user("T", st))
st.confirmed_tag, st.confirmed_at = 104, time.monotonic()
agv_task_queue._running["T"] = Cmd("138")
check("đã xác nhận, xe chưa rời điểm: bỏ qua", h._is_repeat_wait_user("T", st))
agv_task_queue._running["T"] = Cmd("104")
check("lệnh mới đi tới đúng điểm này: nhận", not h._is_repeat_wait_user("T", st))
agv_task_queue._running["T"] = Cmd("138")
st.current_tag = 110
check("điểm khác: nhận", not h._is_repeat_wait_user("T", st))
st.current_tag, st.confirmed_at = 104, time.monotonic() - lah.REPEAT_WAIT_USER_S - 1
check("quá thời gian: nhận", not h._is_repeat_wait_user("T", st))
agv_task_queue._running.pop("T", None)

print(f"\nKẾT QUẢ: {PASS} pass, {FAIL} fail")
raise SystemExit(1 if FAIL else 0)
