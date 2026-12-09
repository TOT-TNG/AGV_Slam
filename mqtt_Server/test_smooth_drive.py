"""Đi mượt qua thẻ (smooth_drive.py): 1 xe chạy → ít gửi lại plan; bỏ lệnh tốc độ lặp. Chạy: python test_smooth_drive.py"""
import line_agv_handler as lah
import smooth_drive as S
from agv_registry import agv_registry

PASS = FAIL = 0


def check(name, cond, extra=""):
    global PASS, FAIL
    PASS, FAIL = PASS + bool(cond), FAIL + (not cond)
    print(f"  {'PASS' if cond else 'FAIL'} {name}" + ("" if cond else f" :: {extra}"))


def P(*items):
    return [{"t": t, "a": a, "v": v} for t, a, v in items]


print("Bỏ lệnh tốc độ lặp")
plan = P((1, 4, 120), (1, 3, 0), (2, 4, 120), (2, 3, 0), (3, 4, 120), (3, 3, 0), (4, 4, 70), (4, 3, 0),
         (5, 6, 0), (5, 4, 70), (5, 3, 0), (6, 1, 0))
got = [(s["t"], s["v"]) for s in S.drop_repeated_speed(plan) if s["a"] == 4]
check("giữ thẻ đầu, chỗ đổi tốc độ và thẻ rẽ", got == [(1, 120), (4, 70), (5, 70)], got)
check("không bỏ bước nào khác", len(S.drop_repeated_speed(plan)) == len(plan) - 2)


def drive(others, kind="tow", n=30):
    """Cho 1 xe đi hết đường n node, trả về danh sách (thẻ lúc gửi, node cuối cửa sổ)."""
    agv_registry.get_config = lambda a: {"agv_type": kind}
    h, tc = lah.line_agv_handler, lah.traffic_coordinator
    tc._registered.clear()
    for o in others:
        tc._registered[o] = {"path": ["900", "901"], "current_idx": 0}
    path = [str(100 + i) for i in range(n)]
    route = lah.LineAGVRoute.__new__(lah.LineAGVRoute)
    route.__dict__.update(full_path=path, window_start=0, window_end=4, is_complete=False, direction="fwd",
                          task_type="delivery", waiting_before_conflict=None, sent_cmd_id="x")
    sent = []

    def send(agv, r, a, b, final, force=False):
        sent.append((a, b))
        r.window_start, r.window_end, r.is_complete = a, b, final

    h._send_window = send
    st = lah.LineAGVState.__new__(lah.LineAGVState)
    h._routes["S1"] = route
    for i in range(1, n):
        st.__dict__.update(current_tag=100 + i, prev_tag=99 + i, driving=True)
        remaining = route.window_end - i
        if route.is_complete:
            break
        h._check_rolling_plan("S1", st)
        check_margin.append(remaining)
    tc._registered.clear()
    return sent


check_margin: list = []
print("Số lần gửi plan trên đường 30 node")
solo = drive([])
check("1 xe: rất ít lần gửi", 0 < len(solo) <= 4, solo)
check("cửa sổ nối tiếp, tới đích", solo and solo[-1][1] == 29, solo)
check("luôn gửi trước khi tới cuối đoạn", min(check_margin) >= S.REFRESH_AT, check_margin)
check("có xe khác: vẫn trượt từng node như cũ", len(drive(["S2"])) >= 15)
check("xe rơ-moóc: như cũ", len(drive([], kind="trailer")) >= 15)

print(f"\nKẾT QUẢ: {PASS} pass, {FAIL} fail")
raise SystemExit(1 if FAIL else 0)
