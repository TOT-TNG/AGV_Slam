"""Tạo lại dữ liệu mẫu (bản đồ + mẫu quy trình) từ database ĐANG CHẠY trên máy lập trình.

Chạy trên máy dev, SAU KHI đã dọn bản đồ thử không muốn đóng gói:
    set PGPASSWORD=...        (hoặc dùng pgpass.conf)
    python deploy/make_seed.py

Chỉ ĐỌC database (pg_dump). Kết quả ghi vào deploy/seed/ (seed_schema.sql + seed_data.sql) — commit hai file này
nếu muốn các máy cài mới có sẵn dữ liệu. Bản đồ là dữ liệu bố trí nhà máy: kho git phải để private.
"""
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import seed_tools as T


def dump(extra: list[str]) -> str:
    cmd = [T.find_pg_tool("pg_dump"), "--no-owner", "--no-privileges", "--encoding=UTF8"]
    for t in T.SEED_TABLES:
        cmd += ["-t", f"public.{t}"]
    r = subprocess.run(cmd + extra, env=T.conn_env(), capture_output=True)
    if r.returncode != 0:
        sys.exit("[SEED] pg_dump lỗi: " + r.stderr.decode("utf-8", "replace")[:500])
    out = r.stdout.decode("utf-8")
    # Bỏ những dòng chỉ PostgreSQL mới (17/18) hiểu — máy nhà máy có thể cài bản 13–16: lệnh \restrict của psql
    # và tham số transaction_timeout sẽ làm bản cũ báo lỗi.
    return "\n".join(ln for ln in out.split("\n")
                     if not ln.startswith(("\\restrict", "\\unrestrict", "SET transaction_timeout")))


def main() -> None:
    os.makedirs(T.SEED_DIR, exist_ok=True)
    schema = dump(["--schema-only"])
    # Chạy lại an toàn: bảng đã có thì bỏ qua (loader chỉ chạy file này khi chưa có bảng gốc)
    schema = schema.replace("CREATE TABLE public.", "CREATE TABLE IF NOT EXISTS public.")
    data = dump(["--data-only", "--column-inserts", "--on-conflict-do-nothing"])
    with open(T.SCHEMA_FILE, "w", encoding="utf-8", newline="\n") as f:
        f.write("-- seed_schema.sql: cấu trúc bảng mẫu (sinh bởi make_seed.py — đừng sửa tay)\n" + schema)
    with open(T.DATA_FILE, "w", encoding="utf-8", newline="\n") as f:
        f.write("-- seed_data.sql: dữ liệu mẫu (sinh bởi make_seed.py — đừng sửa tay)\n" + data)
    n_maps = len(re.findall(r"^INSERT INTO public\.agv_maps ", data, re.M))
    n_rows = len(re.findall(r"^INSERT INTO ", data, re.M))
    print(f"[SEED] Đã ghi {T.SCHEMA_FILE}\n[SEED] Đã ghi {T.DATA_FILE}  ({n_maps} bản đồ, {n_rows} dòng dữ liệu)")


if __name__ == "__main__":
    main()
