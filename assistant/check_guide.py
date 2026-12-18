"""Kiểm tra danh sách "dẫn tới đúng ô" của TOTO còn khớp nhau và khớp với giao diện (chạy: python -I assistant/check_guide.py).

- assistant/assistant.py (GUIDE)  <->  Web_UI/glass_app/assistant.js (GUIDE): cùng mã, cùng trang, cùng loại (node/đường/trang).
- Mỗi ô (el, bulk) phải có thật trong Web_UI/glass_app/map.html; mỗi trang phải có file .html.
Sửa giao diện làm đổi mã ô thì bài này báo lỗi, tránh TOTO chỉ sai chỗ.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
py = (ROOT / "assistant" / "assistant.py").read_text(encoding="utf-8")
js = (ROOT / "Web_UI" / "glass_app" / "assistant.js").read_text(encoding="utf-8")
mp = (ROOT / "Web_UI" / "glass_app" / "map.html").read_text(encoding="utf-8")
errs = []

srv = {m.group(1): (m.group(2), m.group(3)) for m in re.finditer(r'^\s+"((?:map|page)\.[a-z_.]+)":\s*\("([a-z]+)",\s*"(node|edge|)"', py, re.M)}
cli = {}
for m in re.finditer(r"^\s+'((?:map|page)\.[a-z_.]+)':\s*\{([^\n]*)\},?\s*$", js, re.M):
    body = m.group(2)
    page = re.search(r"page: '([a-z]+)'", body)
    kind = re.search(r"kind: '(node|edge)'", body)
    el = re.search(r"el: '([^']+)'", body)
    bulk = re.search(r"bulk: '([^']+)'", body)
    cli[m.group(1)] = (page.group(1) if page else "", kind.group(1) if kind else "", el.group(1) if el else "", bulk.group(1) if bulk else "")

if not srv or not cli:
    errs.append("không đọc được danh sách GUIDE (đổi định dạng?)")
for k in sorted(set(srv) | set(cli)):
    if k not in srv:
        errs.append(f"{k}: có ở trình duyệt, thiếu ở máy chủ")
    elif k not in cli:
        errs.append(f"{k}: có ở máy chủ, thiếu ở trình duyệt")
    elif srv[k] != cli[k][:2]:
        errs.append(f"{k}: trang/loại khác nhau: máy chủ {srv[k]} trình duyệt {cli[k][:2]}")
for k, (page, kind, el, bulk) in cli.items():
    if not (ROOT / "Web_UI" / "glass_app" / f"{page}.html").exists():
        errs.append(f"{k}: không có trang {page}.html")
    if kind:
        if not el:
            errs.append(f"{k}: thiếu ô el")
        elif f'id="{el}"' not in mp:
            errs.append(f"{k}: ô {el} không còn trong map.html")
        if bulk:
            _, _, bk = bulk.split("-", 2)
            side = bulk.split("-")[1]
            lst = "NODE_BULK_FIELDS" if side == "n" else "EDGE_BULK_FIELDS"
            i = mp.find(f"const {lst}")
            j = mp.find("];", i)
            if i < 0 or f"{{k:'{bk}'" not in mp[i:j]:
                errs.append(f"{k}: ô hàng loạt {bulk} không có trong {lst}")
print(f"{len(srv)} mục máy chủ, {len(cli)} mục trình duyệt")
if errs:
    print("\n".join("LỖI " + e for e in errs))
    sys.exit(1)
print("OK: hai danh sách khớp nhau và khớp giao diện")
