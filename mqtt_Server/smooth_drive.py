"""
Đi mượt qua thẻ (xe kéo / xe chở) — xe khựng ở từng thẻ kể cả đoạn cùng tốc độ.
  • Chỉ có 1 xe đang chạy: gửi đoạn DÀI, gần hết mới gửi tiếp → không đè plan mới lên xe ở mỗi thẻ.
  • Bỏ bước đặt tốc độ lặp lại (không đổi) ở thẻ đi thẳng.
Tắt cả hai: LINE_SMOOTH=0. Số node mỗi đoạn dài: LINE_SMOOTH_NODES (mặc định 10 — plan tối đa ~100 bước).
"""
import os

from lidar_rules import uses_new_lidar

RUN, SPEED, LIDAR_OFF, LIDAR_ON = 3, 4, 20, 21
REFRESH_AT = 2                      # còn ngần này node trong plan thì gửi đoạn kế (đủ thời gian trước khi tới WAIT_SYS)


def window_nodes() -> int:
    try:
        return max(4, min(12, int(os.getenv("LINE_SMOOTH_NODES", "10"))))
    except ValueError:
        return 10


def enabled(agv_id: str) -> bool:
    return os.getenv("LINE_SMOOTH", "1").strip() != "0" and uses_new_lidar(agv_id)   # cùng nhóm xe: kéo + chở


def drop_repeated_speed(steps: list) -> list:
    """Bỏ SPEED trùng tốc độ đang chạy ở thẻ đi thẳng (thẻ chỉ có tốc độ/chạy/lidar). Thẻ đầu plan và thẻ có
    rẽ/đổi chiều/dừng giữ nguyên."""
    if not steps:
        return steps
    plain = {}
    for s in steps:
        plain[s.get("t")] = plain.get(s.get("t"), True) and s.get("a") in (RUN, SPEED, LIDAR_OFF, LIDAR_ON)
    out, current, first = [], None, steps[0].get("t")
    for s in steps:
        if s.get("a") == SPEED:
            if s.get("v") == current and s.get("t") != first and plain[s.get("t")]:
                continue
            current = s.get("v")
        out.append(s)
    return out
