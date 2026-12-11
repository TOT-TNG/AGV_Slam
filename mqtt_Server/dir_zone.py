"""Lùi theo LỆNH (gắn vào node ĐÍCH, dùng được cho mọi bản đồ).

Node đích có `bwd_route` = "5" (hoặc "5,9,4": chuỗi/list): khi lệnh đi TỚI node đích này, đoạn đường từ node đầu tiên trong danh sách
tới đích (đường ngắn nhất trên map) phải chạy LÙI. Chỉ cần ghi node BẮT ĐẦU lùi, không phải liệt kê mọi node trung gian.
Lệnh tới đích khác đi qua cùng đoạn đường vẫn đi bình thường (hai chiều tự do).
Node đầu tiên của đoạn lùi là node đổi chiều: xe dừng, quay mũi theo turn_map `_bwd`, rồi lùi tới đích.
Gọi hàm này chỉ cho xe đi được 2 chiều (kiểm tra can_reverse ở phía gọi).
"""
from __future__ import annotations


def listed_nodes(node_actions: dict, dest) -> list:
    raw = ((node_actions or {}).get(str(dest)) or {}).get("bwd_route")
    if isinstance(raw, str):
        raw = raw.replace(";", ",").split(",")
    return [str(x).strip() for x in (raw or []) if str(x).strip()]


def corridor(node_actions: dict, dest, path_fn=None) -> set:
    """Các node thuộc đoạn lùi: node khai báo + mọi node trên đường ngắn nhất từ node khai báo đầu tiên tới đích."""
    nodes = listed_nodes(node_actions, dest)
    if not nodes:
        return set()
    out = set(nodes)
    if path_fn is not None:
        try:
            out |= {str(x) for x in (path_fn(nodes[0], str(dest)) or [])}
        except Exception:
            pass
    return out


def first_change(path: list, cur_dir: str, node_actions: dict, path_fn=None):
    """(k, 'bwd'): k = chỉ số node đổi sang lùi (0 = ngay tại node đầu). (None, cur_dir) nếu không cần đổi."""
    if len(path) < 2 or cur_dir == "bwd":
        return None, cur_dir
    members = corridor(node_actions, path[-1], path_fn) | ({str(path[-1])} if listed_nodes(node_actions, path[-1]) else set())
    if not members:
        return None, cur_dir
    for i in range(len(path) - 1):
        if str(path[i]) in members and str(path[i + 1]) in members:
            return i, "bwd"
    return None, cur_dir
