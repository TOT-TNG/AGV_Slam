"""Đổi chiều lùi → tiến TRƯỚC khi vào thang.

Xe vào cabin luôn TIẾN. Nhưng xe có thể đang đi LÙI (vừa lùi ra khỏi điểm lấy hàng cụt) và tuyến tới thang đi hết chiều lùi
đó → tới cửa thang xe quay ngược. Hàm thuần ở đây chọn NODE ĐỔI CHIỀU: node RẼ cuối cùng trên đường đi (xe dừng, quay mũi
theo cấu hình rẽ của node đó rồi đi tiếp bằng TIẾN). Không có node rẽ nào → không đổi (giữ nguyên hành vi cũ).
"""
from __future__ import annotations

ELEV_PREFIX = "elev_"
CMD_RIDE = "elev_ride"
CMD_RELEASE = "elev_release"


def is_entry_bound(queue: list, dest, zone_nodes) -> bool:
    """True nếu chặng này đi TỚI thang (chưa qua cabin).
    • Hàng đợi phía sau có `elev_ride` trước `elev_release` → chặng của chuỗi đi thang, TRƯỚC khi lên cabin.
    • Gặp `elev_release` trước → chặng RA khỏi thang → False.
    • Hàng đợi không có lệnh thang nào → dựa vào vai trò node đích (điểm xếp hàng/node chờ trước cabin)."""
    saw_elev = False
    for c in queue or []:
        cmd = str((c or {}).get("command") or "")
        if cmd == CMD_RELEASE:
            return False
        if cmd == CMD_RIDE:
            return True
        if cmd.startswith(ELEV_PREFIX):
            saw_elev = True
    if saw_elev:
        return False
    return str(dest) in {str(z) for z in (zone_nodes or ())}


def flip_index(path: list, turn_at) -> int | None:
    """Chỉ số node rẽ CUỐI CÙNG trên path (0 ≤ i ≤ len-2). `turn_at(i)` → hành động rẽ hoặc None (đi thẳng/không rẽ)."""
    last = None
    for i in range(0, len(path) - 1):
        if turn_at(i) is not None:
            last = i
    return last
