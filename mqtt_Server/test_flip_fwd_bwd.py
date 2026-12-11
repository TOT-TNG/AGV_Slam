from line_agv_plan_builder import build_plan_window
NA = {"5": {"lidar_off": "yes", "turn_map": {"1_6_fwd": "left", "6_1_bwd": "right", "6_1_fwd": "right", "1_31_fwd": "straight",
                                              "31_6_bwd": "right", "31_6_fwd": "right", "6_31_bwd": "right", "6_31_fwd": "left"}}}
path = ["5", "6", "9", "4", "52"]
ok = True
def chk(n, cond):
    global ok; ok &= bool(cond); print("OK  " if cond else "FAIL", n)
def plan(flip, prev="1"):
    return build_plan_window(path, 0, 4, {}, False, "system", node_actions=NA, direction="bwd", agv_id="T",
                             initial_prev_tag=prev, flip_from_fwd=flip)["d"]
d = plan(True)
seq = [(s["t"], s["a"]) for s in d if s["t"] == 5]
print(seq)
chk("bước đầu là DIR_FWD (xe đang tiến, quay trước rồi mới lùi)", d[0] == {"t": 5, "a": 7, "v": 0})
chk("rẽ PHẢI (đảo 1_6_fwd=left)", (5, 5) in seq and (5, 6) not in seq)
i_turn, i_wait, i_bwd, i_run = seq.index((5, 5)), seq.index((5, 1)), seq.index((5, 8)), len(seq) - 1 - seq[::-1].index((5, 3))
chk("thứ tự: rẽ → dừng → DIR_BWD → chạy", i_turn < i_wait < i_bwd < i_run)
d0 = plan(False)
chk("không bật cờ: hành vi cũ (DIR_BWD đầu, rẽ TRÁI theo 1_6_fwd)", d0[0]["a"] == 8 and (5, 6) in [(s["t"], s["a"]) for s in d0])
dn = plan(True, prev=None)
chk("không biết prev_tag: quay về cách cũ (DIR_BWD đầu)", dn[0]["a"] == 8)
ds = build_plan_window(["5", "31", "32"], 0, 2, {}, False, "system", node_actions=NA, direction="bwd", agv_id="T",
                       initial_prev_tag="1", flip_from_fwd=True)["d"]
chk("đường thẳng 1→5→31 (không có rẽ): DIR_BWD ngay như cũ", ds[0]["a"] == 8)
print("ALL OK" if ok else "FAILED")
