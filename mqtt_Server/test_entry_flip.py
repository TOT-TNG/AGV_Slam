"""Test đổi chiều lùi→tiến trước thang (entry_flip)."""
import sys, io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8")
import entry_flip as ef
from line_agv_plan_builder import _resolve_turn

ok = fail = 0
def check(name, cond, info=""):
    global ok, fail
    if cond: ok += 1; print("  PASS", name)
    else: fail += 1; print("  FAIL", name, "::", info)

Q_ENTRY = [{"command": "elev_book"}, {"command": "go_to"}, {"command": "elev_call"}, {"command": "go_to"}, {"command": "elev_ride"},
           {"command": "go_to"}, {"command": "elev_release"}, {"command": "go_to"}]
Q_EXIT = [{"command": "elev_release"}, {"command": "go_charge"}]
check("hàng đợi có elev_ride trước elev_release → vào thang", ef.is_entry_bound(Q_ENTRY, "32", ()))
check("hàng đợi gặp elev_release trước → ra thang", not ef.is_entry_bound(Q_EXIT, "11", {"11"}))
check("không có lệnh thang, đích là node vùng thang → vào thang", ef.is_entry_bound([], "32", {"32", "33"}))
check("không có lệnh thang, đích thường → không", not ef.is_entry_bound([], "44", {"32", "33"}))
check("chỉ có elev_release sau ride (đã qua) → không", not ef.is_entry_bound([{"command": "elev_release"}], "32", {"32"}))

# Cấu hình thật của node 5: 6→31 lùi rẽ phải; 6→31 tiến rẽ trái
na = {"5": {"turn_map": {"6_31_bwd": "right", "6_31_fwd": "left", "31_6_bwd": "right", "31_6_fwd": "right", "1_31_fwd": "straight"}},
      "8": {"turn_map": {"4_7_bwd": "right", "7_4_bwd": "left"}},
      "4": {"turn_map": {"9_8_bwd": "left"}}}
path = ["7", "8", "4", "9", "6", "5", "31", "32"]
def turn_at(i):
    frm = path[i - 1] if i > 0 else None
    if not frm: return None
    return _resolve_turn(path[i], frm, path[i + 1], {}, na, "bwd", skip_geometry=True)[0]
k = ef.flip_index(path, turn_at)
check("node đổi chiều là node rẽ CUỐI (5), không phải 8/4", k is not None and path[k] == "5", k)
check("không có node rẽ → None", ef.flip_index(["1", "2", "3"], lambda i: None) is None)
check("1 node đi thẳng → None", ef.flip_index(["1"], lambda i: 1) is None)
print(f"\nKẾT QUẢ: {ok} pass, {fail} fail")
sys.exit(1 if fail else 0)
