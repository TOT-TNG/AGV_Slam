"""Duyệt phản hồi Thích / Không thích của TOTO (chạy TRÊN VPS, người quản trị).

  python -I assistant/review_feedback.py list            # các phản hồi "Không thích" chưa duyệt (ưu tiên có cách xử lý do kỹ sư nhập)
  python -I assistant/review_feedback.py show <id>       # xem đầy đủ
  python -I assistant/review_feedback.py promote <id>    # đưa cách xử lý vào kho kiến thức (knowledge/phan-hoi-ky-su.md)
  python -I assistant/review_feedback.py reject <id>     # bỏ qua
  python -I assistant/review_feedback.py stats

Chỉ nội dung đã qua tay người duyệt mới vào kho kiến thức. promote chặn nội dung giống địa chỉ IP, mật khẩu, khóa
(tài liệu thiết kế/mạng là thông tin mật); nếu chắc chắn an toàn thì thêm --force. Sau khi promote, trợ lý tự nạp lại
tài liệu (không cần khởi động lại); nhớ git add + commit file knowledge/phan-hoi-ky-su.md nếu muốn giữ lại.
"""
import json
import os
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
FB_DIR = Path(os.getenv("FEEDBACK_DIR", str(HERE / "feedback")))
FB = FB_DIR / "feedback.jsonl"
STATE = FB_DIR / "reviewed.json"
KB = HERE / "knowledge" / "phan-hoi-ky-su.md"
SECRET = re.compile(r"\b\d{1,3}(?:\.\d{1,3}){3}\b|mật khẩu|mat khau|password|passwd|api[ _-]?key|token|secret|:\d{4,5}\b|/etc/|\.env", re.I)


def load():
    if not FB.exists():
        return []
    out = []
    for ln in FB.read_text(encoding="utf-8").splitlines():
        try:
            out.append(json.loads(ln))
        except ValueError:
            pass
    return out


def state():
    try:
        return json.loads(STATE.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}


def find(i, rows):
    for r in rows:
        if r["id"] == i:
            return r
    sys.exit(f"Không thấy phản hồi {i}")


def main():
    a = sys.argv[1:]
    if not a:
        print(__doc__)
        return
    rows, st = load(), state()
    if a[0] == "stats":
        up = sum(r["rating"] == "up" for r in rows)
        print(f"Tổng {len(rows)} · Thích {up} · Không thích {len(rows) - up} · có cách xử lý đề xuất {sum(bool(r['correction']) for r in rows)} · đã duyệt {len(st)}")
    elif a[0] == "list":
        todo = [r for r in rows if r["rating"] == "down" and r["id"] not in st]
        todo.sort(key=lambda r: (not r["correction"], r["ts"]))
        for r in todo:
            print(f"[{r['id']}] {r['ts']} trang:{r['page'] or '-'} {'CÓ CÁCH XỬ LÝ' if r['correction'] else ''}\n   Hỏi: {r['question'][:110]}\n   Đề xuất: {r['correction'][:140]}")
        print(f"\n{len(todo)} phản hồi chờ duyệt")
    elif a[0] == "show" and len(a) > 1:
        r = find(a[1], rows)
        print(json.dumps(r, ensure_ascii=False, indent=1))
    elif a[0] == "reject" and len(a) > 1:
        find(a[1], rows)
        st[a[1]] = "rejected"
        FB_DIR.mkdir(parents=True, exist_ok=True)
        STATE.write_text(json.dumps(st, ensure_ascii=False, indent=1), encoding="utf-8")
        print("Đã bỏ qua", a[1])
    elif a[0] == "promote" and len(a) > 1:
        r = find(a[1], rows)
        if not r["correction"].strip():
            sys.exit("Phản hồi này không có cách xử lý do kỹ sư nhập; không có gì để đưa vào kho kiến thức.")
        if SECRET.search(r["correction"] + r["question"]) and "--force" not in a:
            sys.exit("Nội dung có vẻ chứa thông tin mật (IP, mật khẩu, khóa, cổng...). Sửa lại hoặc dùng --force nếu chắc chắn an toàn.")
        head = "# Kinh nghiệm xử lý từ kỹ sư\n\nCác cách xử lý do kỹ sư vận hành nhập và đã được quản trị viên duyệt.\n"
        q = re.sub(r"\s+", " ", r["question"]).strip()[:160]
        block = f"\n### {q}\n\n{r['correction'].strip()}\n"
        if not KB.exists():
            KB.write_text(head, encoding="utf-8")
        with KB.open("a", encoding="utf-8") as fh:
            fh.write(block)
        st[a[1]] = "promoted"
        STATE.write_text(json.dumps(st, ensure_ascii=False, indent=1), encoding="utf-8")
        print(f"Đã thêm vào {KB.name}:\n{block}")
    else:
        print(__doc__)


if __name__ == "__main__":
    main()
