"""Kiểm tra danh sách "TOTO chỉ chỗ trên giao diện" (chạy: python -I assistant/check_guide.py).

Nguồn duy nhất: Web_UI/glass_app/guide_targets.json. Bài này kiểm tra:
- assistant.js đã đồng bộ với JSON (nếu lệch: python -I assistant/sync_guide.py);
- mỗi đích có trang .html thật, mỗi ô (el, bulk) còn tồn tại trong trang đó, các bước chuẩn bị (click / call) còn tồn tại;
- mã đích đúng dạng, không trùng; mã "need" có trong bảng needs.
Sửa giao diện làm đổi mã ô thì bài này báo lỗi, tránh TOTO chỉ sai chỗ.
"""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GA = ROOT / "Web_UI" / "glass_app"
errs = []
data = json.loads((GA / "guide_targets.json").read_text(encoding="utf-8"))
targets, needs = data["targets"], data["needs"]

r = subprocess.run([sys.executable, "-I", "-X", "utf8", str(ROOT / "assistant" / "sync_guide.py"), "--check"], capture_output=True, text=True, encoding="utf-8")
if r.returncode != 0:
    errs.append((r.stdout or r.stderr).strip())

pages = {}
def html(page):
    if page not in pages:
        f = GA / f"{page}.html"
        pages[page] = f.read_text(encoding="utf-8") if f.exists() else None
    return pages[page]

seen = set()
for t in targets:
    tid = t["id"]
    if tid in seen:
        errs.append(f"{tid}: mã trùng")
    seen.add(tid)
    if not re.match(r"^[a-z]+(\.[a-z_]+)+$", tid):
        errs.append(f"{tid}: mã sai dạng")
    h = html(t["page"])
    if h is None:
        errs.append(f"{tid}: không có trang {t['page']}.html")
        continue
    if t.get("need") and t["need"] not in needs:
        errs.append(f"{tid}: need '{t['need']}' không có trong needs")
    if t.get("kind") not in ("", "node", "edge"):
        errs.append(f"{tid}: kind sai")
    if t.get("kind") and t["page"] != "map":
        errs.append(f"{tid}: kind node/edge chỉ dùng cho trang map")
    el = t.get("el", "")
    if el and f'id="{el}"' not in h:
        errs.append(f"{tid}: ô {el} không còn trong {t['page']}.html")
    bulk = t.get("bulk", "")
    if bulk:
        parts = bulk.split("-", 2)
        lst = "NODE_BULK_FIELDS" if parts[1] == "n" else "EDGE_BULK_FIELDS"
        i = h.find(f"const {lst}")
        j = h.find("];", i)
        if i < 0 or f"{{k:'{parts[2]}'" not in h[i:j]:
            errs.append(f"{tid}: ô hàng loạt {bulk} không có trong {lst}")
    for st in t.get("pre", []):
        if "click" in st and f'id="{st["click"]}"' not in h:
            errs.append(f"{tid}: nút chuẩn bị {st['click']} không còn")
        if "call" in st and not re.search(rf"(function\s+{re.escape(st['call'])}\s*\(|window\.{re.escape(st['call'])}\s*=)", h):
            errs.append(f"{tid}: hàm chuẩn bị {st['call']} không còn trong {t['page']}.html")
print(f"{len(targets)} đích, {len(needs)} nhắc điều kiện")
if errs:
    print("\n".join("LỖI " + e for e in errs))
    sys.exit(1)
print("OK: assistant.js đã đồng bộ, mọi ô và bước chuẩn bị còn tồn tại trong giao diện")
