import dir_zone as dz
na = {"W": {"bwd_route": "5, 9,4"}, "L": {"bwd_route": ["5", "9"]}, "R": {"bwd_route": "5"}}
# đường ngắn nhất giả: 5→6→9→4→52→21→24→36→37→38→121
LINE = ["5", "6", "9", "4", "52", "21", "24", "36", "37", "38", "121"]
def pf(a, b):
    return LINE[LINE.index(a):LINE.index(b) + 1]
ok = True
def chk(n, got, exp):
    global ok
    if got != exp: ok = False
    print(("OK  " if got == exp else "FAIL"), n, got, exp)
full = ["1"] + LINE
chk("log thật: 1→5→6→...→121, chỉ khai node 5", dz.first_change(full, "fwd", {"121": {"bwd_route": "5"}}, pf), (1, "bwd"))
chk("khai '5,9,4' (thiếu node 6, 52...) vẫn chạy", dz.first_change(full, "fwd", {"121": {"bwd_route": "5,9,4"}}, pf), (1, "bwd"))
chk("bắt đầu tại 5", dz.first_change(LINE, "fwd", {"121": {"bwd_route": "5"}}, pf), (0, "bwd"))
chk("bắt đầu giữa vùng (node 4)", dz.first_change(LINE[3:], "fwd", {"121": {"bwd_route": "5"}}, pf), (0, "bwd"))
chk("đã lùi sẵn", dz.first_change(LINE, "bwd", {"121": {"bwd_route": "5"}}, pf), (None, "bwd"))
chk("lệnh khác đích (không cấu hình)", dz.first_change(["1", "5", "6", "9", "4", "8", "7"], "fwd", {"121": {"bwd_route": "5"}}, pf), (None, "fwd"))
chk("không có path_fn: chỉ node khai báo", dz.first_change(["3", "5", "9", "W"], "fwd", na), (1, "bwd"))
chk("node 5 không nằm trên đường", dz.first_change(["1", "2", "3", "121"], "fwd", {"121": {"bwd_route": "5"}}, pf), (None, "fwd"))
print("ALL OK" if ok else "FAILED")
