"""Đẩy dữ liệu mẫu (bản đồ + mẫu quy trình) vào PostgreSQL của máy mới cài.

setup.py (cài tự động) gọi sẵn bước này. Cài PostgreSQL tay thì chạy:
    set PGPASSWORD=...         (mật khẩu user postgres; hoặc dùng pgpass.conf)
    python deploy/load_seed.py

An toàn chạy lại nhiều lần: nếu database ĐÃ có bản đồ thì KHÔNG làm gì (không ghi đè dữ liệu nhà máy).
Không chạm vào dữ liệu riêng từng nhà máy (xe, lệnh, lịch sử, tài khoản, tích hợp…).
"""
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import seed_tools as T


def psql(args: list[str]):
    """Chạy psql, gom đầu ra (setval/set_config rất ồn); lỗi thì in ra stderr."""
    cmd = [T.find_pg_tool("psql"), "-X", "-q", "-v", "ON_ERROR_STOP=1"] + args
    r = subprocess.run(cmd, env=T.conn_env(), capture_output=True, text=True, encoding="utf-8", errors="replace")
    if r.returncode != 0 and r.stderr:
        print(r.stderr.strip()[:800])
    return r


def scalar(sql: str) -> str:
    r = psql(["-At", "-c", sql])
    if r.returncode != 0:
        sys.exit("[SEED] Không truy vấn được PostgreSQL: " + (r.stderr or "").strip()[:300])
    return (r.stdout or "").strip()


def main() -> int:
    if not (os.path.exists(T.SCHEMA_FILE) and os.path.exists(T.DATA_FILE)):
        print("[SEED] Không có deploy/seed/seed_schema.sql + seed_data.sql — bỏ qua (máy này không đóng gói dữ liệu mẫu).")
        return 0
    has_table = scalar(f"select to_regclass('public.{T.GUARD_TABLE}') is not null") == "t"
    if has_table and int(scalar(f"select count(*) from public.{T.GUARD_TABLE}") or 0) > 0:
        print("[SEED] Database đã có bản đồ — giữ nguyên, không nạp dữ liệu mẫu.")
        return 0
    if not has_table:
        print("[SEED] Tạo bảng bản đồ/quy trình...")
        if psql(["-f", T.SCHEMA_FILE]).returncode != 0:
            print("[SEED] LỖI khi tạo bảng — dừng, chưa nạp dữ liệu.")
            return 1
    print("[SEED] Nạp dữ liệu mẫu (1 giao dịch, lỗi thì tự huỷ toàn bộ)...")
    if psql(["--single-transaction", "-f", T.DATA_FILE]).returncode != 0:
        print("[SEED] LỖI khi nạp dữ liệu — không có gì được ghi.")
        return 1
    n = scalar(f"select count(*) from public.{T.GUARD_TABLE}")
    print(f"[SEED] OK: đã nạp {n} bản đồ mẫu.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
