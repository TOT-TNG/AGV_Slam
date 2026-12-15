"""Giao diện chính của hệ thống (các trang tĩnh trong glass_app/).

Mỗi trang là một file HTML đầy đủ (thanh menu + nội dung) gọi thẳng API của
mqtt_Server (cổng 8000). Dash chỉ còn lo trang đăng nhập; file này:
  - phục vụ /app/<file>  (HTML, JS, CSS dùng chung),
  - đổi các đường dẫn cũ (/home, /task-list, ...) sang trang mới,
  - cung cấp /agv-ui/add và /agv-ui/delete cho trang Quản lý AGV
    (thêm / xoá xe ghi thẳng vào bảng agv_devices, như agv_manager.py trước đây).
"""
import os
import re

from flask import abort, jsonify, redirect, request, send_from_directory

_HERE = os.path.dirname(os.path.abspath(__file__))
GLASS_DIR = os.path.join(_HERE, "glass_app")

# đường dẫn của giao diện cũ -> trang mới
LEGACY = {
    "/home": "home", "/create-map": "map", "/map-view": "map", "/agv-manager": "agv",
    "/elevator": "elevator", "/task-create": "taskcreate", "/task-manager": "tasklist",
    "/task-list": "tasklist", "/task-execute": "monitor", "/simulation": "simfleet",
    "/statistics": "statistics", "/integration": "settings?tab=integration",
    "/settings-broker": "settings?tab=broker",
    "/journal-history": "journal?tab=history", "/journal-logs": "journal?tab=logs",
}


def _page_url(target: str) -> str:
    name, _, query = target.partition("?")
    return f"/app/{name}.html" + (f"?{query}" if query else "")


def legacy_target(pathname: str):
    """Đường dẫn mới cho một đường dẫn của giao diện cũ (None nếu không có)."""
    p = (pathname or "").rstrip("/")
    if p.startswith("/home/") and p != "/home":
        p = p[len("/home"):]
    t = LEGACY.get(p)
    return _page_url(t) if t else None


def register_routes(server):
    @server.get("/app/<path:filename>")
    def glass_static(filename):
        resp = send_from_directory(GLASS_DIR, filename)
        resp.headers["Cache-Control"] = "no-cache"
        return resp

    for old in list(LEGACY) + ["/home/" + k.lstrip("/") for k in LEGACY if k != "/home"]:
        def _go(old=old):
            q = request.query_string.decode()
            url = legacy_target(old)
            if q and "?" not in url:
                url += "?" + q
            return redirect(url)
        server.add_url_rule(old, endpoint="legacy_" + re.sub(r"\W", "_", old), view_func=_go)

    @server.post("/agv-ui/add")
    def agv_ui_add():
        import agv_manager as am
        data = request.get_json(silent=True) or {}
        agv_type = str(data.get("agv_type") or "").strip()
        if not agv_type:
            return jsonify(ok=False, error="agv_type is required"), 400
        # tên tự sinh AGVnn theo SỐ LỚN NHẤT đang có (đếm số lượng sẽ trùng tên khi dãy có khoảng trống)
        top = 0
        for row in am.load_agvs():
            m = re.fullmatch(r"AGV(\d+)", str(row.get("name", "")))
            if m:
                top = max(top, int(m.group(1)))
        name = f"AGV{top + 1:02d}"
        am.upsert_agv(name, agv_type, ip=None, port=None,
                      map_id=data.get("map_id") or None,
                      factory=(str(data.get("factory") or "").strip() or "tot"),
                      can_reverse=bool(data.get("can_reverse", True)))
        _reload_registry()
        return jsonify(ok=True, agv_id=name)

    @server.post("/agv-ui/delete")
    def agv_ui_delete():
        import agv_manager as am
        data = request.get_json(silent=True) or {}
        name = str(data.get("agv_id") or "").strip()
        if not name:
            return jsonify(ok=False, error="agv_id is required"), 400
        am.delete_agv(name)
        _reload_registry()
        return jsonify(ok=True)


def _reload_registry():
    """Báo server điều phối nạp lại danh sách xe (bỏ qua nếu server chưa chạy)."""
    try:
        import requests
        requests.post("http://localhost:8000/api/registry/reload", timeout=2)
    except Exception:
        pass
