import dir_zone as dz
na = {"W": {"bwd_route": "5, 9,4"}, "L": {"bwd_route": ["5", "9"]}}
ok = True
def chk(n, got, exp):
    global ok
    if got != exp: ok = False
    print(("OK  " if got == exp else "FAIL"), n, got, exp)
chk("từ trạm sạc qua 5", dz.first_change(["3","5","9","4","W"], "fwd", na), (1,"bwd"))
chk("bắt đầu tại 5", dz.first_change(["5","9","4","W"], "fwd", na), (0,"bwd"))
chk("bắt đầu tại 9", dz.first_change(["9","4","W"], "fwd", na), (0,"bwd"))
chk("đã lùi sẵn", dz.first_change(["5","9","4","W"], "bwd", na), (None,"bwd"))
chk("lệnh khác qua cùng đoạn", dz.first_change(["3","5","9","4","X"], "fwd", na), (None,"fwd"))
chk("đích không cấu hình", dz.first_change(["1","2"], "fwd", na), (None,"fwd"))
chk("đích L, 5→9→L", dz.first_change(["2","5","9","L"], "fwd", na), (1,"bwd"))
chk("chỉ 4→W", dz.first_change(["4","W"], "fwd", na), (0,"bwd"))
print("ALL OK" if ok else "FAILED")
