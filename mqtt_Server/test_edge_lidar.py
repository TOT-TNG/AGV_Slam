"""Test: cạnh cấu hình tắt LIDAR 'cả 2 chiều' phải tắt khi xe đi src→dst VÀ dst→src.
Chạy: PYTHONIOENCODING=utf-8 python test_edge_lidar.py"""
from line_agv_plan_builder import build_edge_lidar

_p = _f = 0


def check(c, m):
    global _p, _f
    if c:
        _p += 1; print("  PASS:", m)
    else:
        _f += 1; print("  FAIL:", m)


r = build_edge_lidar([{"id_source": "1", "id_dest": "2", "lidar_off_dir": "both"}])
check(r == {"1_2": "both", "2_1": "both"}, f"both → hai khoá: {r}")
r = build_edge_lidar([{"id_source": "1", "id_dest": "2", "lidar_off": True}])
check(r == {"1_2": "both", "2_1": "both"}, f"dữ liệu cũ (boolean) → hai khoá: {r}")
r = build_edge_lidar([{"id_source": "1", "id_dest": "2", "lidar_off_dir": "fwd"}])
check(r == {"1_2": "fwd"}, f"fwd giữ nguyên, không thêm chiều ngược: {r}")
r = build_edge_lidar([{"id_source": "1", "id_dest": "2", "lidar_off_dir": "both"},
                      {"id_source": "2", "id_dest": "1", "lidar_off_dir": "fwd"}])
check(r["2_1"] == "fwd" and r["1_2"] == "both", f"cạnh ngược khai riêng không bị ghi đè: {r}")
r = build_edge_lidar([{"id_source": "1", "id_dest": "2", "lidar_off_dir": "none"}])
check(r == {}, "none → không tắt")
print()
print(f"KẾT QUẢ: {_p} pass, {_f} fail")
raise SystemExit(1 if _f else 0)
