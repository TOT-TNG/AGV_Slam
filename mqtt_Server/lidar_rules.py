"""
Luật lidar cho firmware 2026-12-09 (fms-lidar-gate.md) — chỉ xe KÉO và xe CHỞ; xe rơ-moóc giữ nguyên như cũ.
  • LIDAR_OFF giữ nguyên qua các plan sau → mỗi plan phải tự ghi trạng thái lidar ở thẻ đầu.
  • LIDAR_GATE 40/41: xe dừng tại thẻ, quét lidar, trống 1s mới tự đi (dùng trước cửa thang).
Hàm thuần trên danh sách bước plan [{"t","a","v"}].
"""
import os

WAIT_SYS, WAIT_USER, RUN, SPEED, TURN_R, TURN_L = 1, 2, 3, 4, 5, 6
LIDAR_OFF, LIDAR_ON, WAIT_CHARGE = 20, 21, 35
GATE_FWD, GATE_BWD = 40, 41
LIDAR_DAI_ON, LIDAR_DAI_OFF = 38, 39   # quét xa khi đang chạy tiến, bền tới 39 / run / WAIT_CHARGE
BLOCKED_ERROR = "LIDAR_BLOCKED"
BLOCKED_ALERT_S = 60.0          # bị chắn quá ngần này → cảnh báo người vận hành (không tự huỷ)

NEW_LIDAR_TYPES = ("tow", "carry")
_WAITS = (WAIT_SYS, WAIT_USER, WAIT_CHARGE)


def uses_new_lidar(agv_id: str) -> bool:
    try:
        from agv_registry import agv_registry
        return str(agv_registry.get_config(agv_id).get("agv_type") or "").strip().lower() in NEW_LIDAR_TYPES
    except Exception:
        return False


def gate_enabled() -> bool:
    """Bước quét cửa thang MẶC ĐỊNH TẮT: đặt ELEVATOR_LIDAR_GATE=1 sau khi đã nạp firmware 2026-12-09 cho mọi xe kéo/chở."""
    return os.getenv("ELEVATOR_LIDAR_GATE", "0").strip() == "1"


def is_blocked(errors) -> bool:
    return any(isinstance(e, dict) and e.get("errorType") == BLOCKED_ERROR for e in (errors or []))


def ensure_lidar_state(steps: list) -> list:
    """Xe sắp rời thẻ đầu mà plan không nói gì về lidar → chèn LIDAR_ON (trước đây firmware tự bật khi nhận plan mới).
    Thẻ đầu có lệnh quay thì để nguyên: đang ở giữa chuỗi rẽ, builder tự bật lại sau khi quay."""
    if not steps:
        return steps
    first = steps[0].get("t")
    head = []
    for s in steps:
        if s.get("t") != first:
            break
        head.append(s.get("a"))
    if RUN not in head or any(a in head for a in (LIDAR_OFF, LIDAR_ON, TURN_L, TURN_R)):
        return steps
    return [{"t": first, "a": LIDAR_ON, "v": 0}] + list(steps)


def insert_gate(steps: list, tag, direction: str) -> list:
    """Chèn bước quét tại `tag`: sau các bước đặt chiều/quay/bật lidar, trước SPEED + RUN rời thẻ."""
    group = [i for i, s in enumerate(steps) if str(s.get("t")) == str(tag)]
    if any(steps[i].get("a") in (GATE_FWD, GATE_BWD) for i in group):
        return steps
    runs = [i for i in group if steps[i].get("a") == RUN]
    if not runs:
        return steps
    at = runs[-1]
    while at - 1 in group and steps[at - 1].get("a") in (SPEED, LIDAR_OFF):
        at -= 1
    gate = {"t": steps[at]["t"], "a": GATE_BWD if direction == "bwd" else GATE_FWD, "v": 0}
    return list(steps[:at]) + [gate] + list(steps[at:])


def gate_pending(steps: list, tag) -> bool:
    """Xe đứng ở `tag` và plan có bước quét tại đó chưa qua (không nằm sau 1 bước dừng chờ)."""
    for s in steps or []:
        if str(s.get("t")) != str(tag):
            continue
        if s.get("a") in _WAITS:
            return False
        if s.get("a") in (GATE_FWD, GATE_BWD):
            return True
    return False


def lidar_off_at(steps: list, tag) -> bool:
    """Theo plan đã gửi, khi xe đang ở `tag` thì lidar có đang được tắt không."""
    off, reached = False, False
    for s in steps or []:
        here = str(s.get("t")) == str(tag)
        if reached and not here:
            return off
        reached = reached or here
        if here and s.get("a") in _WAITS:
            return off
        if s.get("a") in (LIDAR_OFF, LIDAR_ON):
            off = s["a"] == LIDAR_OFF
    return off if reached else False


DIR_FWD, DIR_BWD = 7, 8


def lidar_off_both_on_leave(steps: list, arrived_bwd_tag) -> list:
    """Xe vừa LÙI vào `arrived_bwd_tag` (sau lưng thường là tường/xe hàng) rồi rời bằng TIẾN: LIDAR_OFF chỉ tắt lidar của chiều đang chạy
    → lidar sau vẫn bật, báo vật cản ngay. Nếu plan tắt lidar ở thẻ đầu, chèn thêm LIDAR_OFF TRƯỚC DIR_FWD (lúc firmware còn ở chiều
    lùi) để tắt nốt lidar phía sau. Không đụng plan khác."""
    if not steps or arrived_bwd_tag is None:
        return steps
    first = steps[0].get("t")
    if str(first) != str(arrived_bwd_tag) or steps[0].get("a") != DIR_FWD:
        return steps
    head = []
    for s in steps:
        if s.get("t") != first:
            break
        head.append(s.get("a"))
    if RUN not in head or LIDAR_OFF not in head:
        return steps
    return [{"t": first, "a": LIDAR_OFF, "v": 0}] + list(steps)
