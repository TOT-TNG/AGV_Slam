"""Công cụ dùng chung cho make_seed.py / load_seed.py — tìm psql/pg_dump và đọc thông số kết nối từ biến môi trường.

KHÔNG chứa mật khẩu: mật khẩu lấy từ biến môi trường PGPASSWORD (hoặc pgpass.conf của máy).
"""
import glob
import os
import shutil
import sys

# Các bảng DỮ LIỆU MẪU được đóng gói và tự đẩy vào PostgreSQL khi cài server mới.
# Chỉ gồm bản đồ + mẫu quy trình. KHÔNG đưa vào: xe thật của từng nhà máy (agv_devices), lệnh/lịch sử/log,
# lịch chạy tự động, tài khoản người dùng, tích hợp (có khoá API/token), WiFi, danh mục thang máy.
SEED_TABLES = [
    "agv_maps",
    "agv_map_points",
    "agv_map_roads",
    "agv_map_benziers",
    "agv_map_codes",
    "agv_workflow_templates",
]
# Bảng gốc: có dòng nào trong đây thì coi như DB ĐÃ có dữ liệu, loader KHÔNG ghi đè.
GUARD_TABLE = "agv_maps"

SEED_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "seed")
SCHEMA_FILE = os.path.join(SEED_DIR, "seed_schema.sql")
DATA_FILE = os.path.join(SEED_DIR, "seed_data.sql")


def find_pg_tool(name: str) -> str:
    """Tìm psql / pg_dump: biến PGBIN > PATH > thư mục cài mặc định của PostgreSQL."""
    exe = name + (".exe" if os.name == "nt" else "")
    pgbin = os.environ.get("PGBIN", "").strip()
    if pgbin and os.path.exists(os.path.join(pgbin, exe)):
        return os.path.join(pgbin, exe)
    found = shutil.which(name)
    if found:
        return found
    pats = (["C:/Program Files/PostgreSQL/*/bin/" + exe] if os.name == "nt"
            else ["/usr/lib/postgresql/*/bin/" + name, "/usr/pgsql-*/bin/" + name])
    for pat in pats:
        hits = sorted(glob.glob(pat), reverse=True)   # bản mới nhất trước
        if hits:
            return hits[0]
    sys.exit(f"[SEED] Không tìm thấy '{name}'. Cài PostgreSQL hoặc đặt biến PGBIN trỏ tới thư mục bin của nó.")


def conn_env() -> dict:
    """Thông số kết nối từ biến môi trường chuẩn của PostgreSQL (mặc định localhost:5432, user postgres, DB TOT_AGV)."""
    env = os.environ.copy()
    env.setdefault("PGHOST", "localhost")
    env.setdefault("PGPORT", "5432")
    env.setdefault("PGUSER", "postgres")
    env.setdefault("PGDATABASE", "TOT_AGV")
    env.setdefault("PGCLIENTENCODING", "UTF8")
    return env
