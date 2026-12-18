"""Đồng bộ danh sách đích của "TOTO chỉ chỗ" từ Web_UI/glass_app/guide_targets.json vào Web_UI/glass_app/assistant.js.

  python -I assistant/sync_guide.py          # ghi lại khối dữ liệu giữa hai dấu // GUIDE:BEGIN và // GUIDE:END
  python -I assistant/sync_guide.py --check  # chỉ kiểm tra có lệch không (thoát mã 1 nếu lệch)

assistant.py đọc thẳng file JSON này, nên chỉ cần sửa JSON rồi chạy lệnh trên cho assistant.js.
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "Web_UI" / "glass_app" / "guide_targets.json"
DST = ROOT / "Web_UI" / "glass_app" / "assistant.js"
BEGIN, END = "// GUIDE:BEGIN", "// GUIDE:END"


def render() -> str:
    d = json.loads(SRC.read_text(encoding="utf-8"))
    j = lambda o: json.dumps(o, ensure_ascii=False, separators=(", ", ": "))
    lines = [BEGIN + " (tạo bởi assistant/sync_guide.py từ guide_targets.json — đừng sửa tay)",
             "  const GUIDE_NEEDS = " + j(d["needs"]) + ";", "  const GUIDE = {"]
    for t in d["targets"]:
        body = {k: v for k, v in t.items() if k != "id"}
        lines.append(f"    {j(t['id'])}: {j(body)},")
    lines += ["  };", "  " + END]
    return "\n".join(lines)


def main() -> int:
    raw = DST.read_bytes().decode("utf-8")
    crlf = "\r\n" in raw
    s = raw.replace("\r\n", "\n")
    i, k = s.find(BEGIN), s.find(END)
    if i < 0 or k < 0:
        print("assistant.js chưa có cặp dấu GUIDE:BEGIN / GUIDE:END")
        return 1
    k += len(END)
    # lui về đầu dòng của dấu BEGIN (giữ thụt lề 2 khoảng trắng)
    i0 = s.rfind("\n", 0, i) + 1
    new = s[:i0] + "  " + render() + s[k:]
    if new == s:
        print("assistant.js đã khớp guide_targets.json")
        return 0
    if "--check" in sys.argv:
        print("LỆCH: assistant.js khác guide_targets.json — chạy python -I assistant/sync_guide.py")
        return 1
    DST.write_bytes((new.replace("\n", "\r\n") if crlf else new).encode("utf-8"))
    print("Đã cập nhật assistant.js từ guide_targets.json")
    return 0


if __name__ == "__main__":
    sys.exit(main())
