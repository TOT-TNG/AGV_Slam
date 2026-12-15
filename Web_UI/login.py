# login.py
"""Trang đăng nhập.

Giao diện nằm ở assets/login.js + assets/login.css (được dựng vào
#tot-login-root); file này giữ layout rỗng và kiểm tra tài khoản ở máy chủ.
"""
import hashlib

from dash import html
from flask import jsonify, request

# Tài khoản mẫu
HARD_CODED_USER = "admin"
HARD_CODED_PASS_HASH = hashlib.sha256("agv2025".encode()).hexdigest()

# ================= LAYOUT =================
# html.Main (khác html.Div của các trang trong) để React dựng lại hẳn khi đổi trang
login_layout = html.Main(id="tot-login-root")


# ================= KIỂM TRA ĐĂNG NHẬP =================
def check_credentials(username, password):
    if not isinstance(username, str) or not isinstance(password, str):
        return False
    return (username == HARD_CODED_USER
            and hashlib.sha256(password.encode()).hexdigest() == HARD_CODED_PASS_HASH)


def register_login_routes(server):
    @server.post("/auth/login")
    def auth_login():
        data = request.get_json(silent=True)
        if not isinstance(data, dict):
            data = {}
        return jsonify(ok=check_credentials(data.get("username"), data.get("password")))
