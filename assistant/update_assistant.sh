#!/bin/bash
# Chạy TRÊN VPS (sau git pull): tạo/cập nhật venv, cài service agv-assistant, khởi động lại, kiểm tra health.
# KHÔNG đụng tới gateway, nginx, frps. Không ghi đè /etc/agv-assistant.env nếu đã có (chứa khóa API).
set -euo pipefail
cd "$(dirname "$0")"
DIR=$(pwd)
ENV_FILE=/etc/agv-assistant.env
RUN_USER=${SUDO_USER:-$(id -un)}

[ -d .venv ] || python3 -m venv .venv
.venv/bin/pip install -q --upgrade pip
.venv/bin/pip install -q -r requirements.txt

if [ ! -f "$ENV_FILE" ]; then
    sudo tee "$ENV_FILE" >/dev/null <<ENVEOF
# Khóa tạo ở Google AI Studio. Không đưa file này lên git.
GEMINI_API_KEY=
GEMINI_MODEL=gemini-3.5-flash-lite
ASSISTANT_PROVIDER=gemini
ENVEOF
    sudo chmod 600 "$ENV_FILE"
    echo "== Đã tạo $ENV_FILE — hãy điền GEMINI_API_KEY rồi: sudo systemctl restart agv-assistant"
fi

# nginx chạy trong Docker nên không với tới 127.0.0.1 của máy chủ (giống gateway): mặc định lắng nghe 0.0.0.0
# — chặn cổng 9100 từ bên ngoài bằng tường lửa (ufw deny 9100) để chỉ nginx trong máy vào được.
grep -q '^ASSISTANT_BIND=' "$ENV_FILE" || echo 'ASSISTANT_BIND=0.0.0.0' | sudo tee -a "$ENV_FILE" >/dev/null

sudo tee /etc/systemd/system/agv-assistant.service >/dev/null <<UNIT
[Unit]
Description=TOT ACS Assistant (tra cứu tài liệu + Gemini)
After=network.target

[Service]
User=$RUN_USER
WorkingDirectory=$DIR
EnvironmentFile=$ENV_FILE
ExecStart=$DIR/.venv/bin/uvicorn assistant:app --host \${ASSISTANT_BIND} --port 9100 --workers 1
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
UNIT
sudo systemctl daemon-reload
sudo systemctl enable agv-assistant >/dev/null 2>&1 || true
sudo systemctl restart agv-assistant
sleep 3
health=$(curl -fs -m 5 http://127.0.0.1:9100/health || true)
if [[ "$health" == *'"status":"ok"'* ]]; then
    echo "== Assistant OK: $health"
else
    echo "!! Assistant không lên — xem: journalctl -u agv-assistant -n 30 --no-pager"
    exit 1
fi
