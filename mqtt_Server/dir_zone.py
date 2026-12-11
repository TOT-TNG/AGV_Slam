"""Lùi theo LỆNH (gắn vào node ĐÍCH, dùng được cho mọi bản đồ).

Node đích có `bwd_route` = "5,9,4" (chuỗi hoặc list): chỉ khi lệnh đi TỚI node này, các cạnh nối giữa các node trong danh sách
(và tới chính node đích) phải chạy LÙI. Lệnh tới đích khác đi qua cùng đoạn đường vẫn đi bình thường (hai chiều tự do).
Node đầu tiên của đoạn lùi là node đổi chiều: xe dừng, quay mũi theo turn_map `_bwd`, rồi lùi tới đích.
Gọi hàm này chỉ cho xe đi được 2 chiều (kiểm tra can_reverse ở phía gọi).
"""
from __future__ import annotations


def route_nodes(node_actions: dict, dest) -> set:
    raw = ((node_actions or {}).get(str(dest)) or {}).get("bwd_route")
    if isinstance(raw, str):
        raw = raw.replace(";", ",").split(",")
    return {str(x).strip() for x in (raw or []) if str(x).strip()}


def first_change(path: list, cur_dir: str, node_actions: dict):
    """(k, 'bwd'): k = chỉ số node đổi sang lùi (0 = ngay tại node đầu). (None, cur_dir) nếu không cần đổi."""
    if len(path) < 2 or cur_dir == "bwd":
        return None, cur_dir
    corridor = route_nodes(node_actions, path[-1])
    if not corridor:
        return None, cur_dir
    members = corridor | {str(path[-1])}
    for i in range(len(path) - 1):
        if str(path[i]) in corridor and str(path[i + 1]) in members:
            return i, "bwd"
    return None, cur_dir
