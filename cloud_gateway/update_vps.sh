#!/bin/bash
# Chạy TRÊN VPS: trong bản git clone, hoặc do deploy_update.py gọi. Cập nhật gateway + app web, lỗi thì tự quay lại bản cũ.
# KHÔNG đụng factories.json, nginx, frps, systemd.
#   bash update_vps.sh            # cả hai
#   bash update_vps.sh gateway    # chỉ gateway
#   bash update_vps.sh mobile     # chỉ app web
set -euo pipefail
cd "$(dirname "$0")"
WHAT="${1:-all}"
TS=$(date +%Y%m%d-%H%M%S)

if [ -f known.sha256 ]; then          # gói do deploy_update.py gửi lên
    GW_SRC=gateway.py
    APP_SRC=app_tot
    KNOWN=known.sha256
else                                  # chạy thẳng trong bản git clone
    GW_SRC=gateway/gateway.py
    APP_SRC=../MobileApp_TOT/app_tot
    KNOWN=$(mktemp)
    for c in $(git log --format=%H -- "$GW_SRC"); do
        git show "$c:cloud_gateway/$GW_SRC" | tr -d '\r' | sha256sum | cut -d' ' -f1
    done > "$KNOWN"
fi

update_gateway() {
    local dir live
    dir=$(systemctl show agv-gateway -p WorkingDirectory --value)
    dir=${dir:-/etc/agv-gateway}

    # File đang chạy là liên kết tới bản trong git: git pull đã cập nhật, chỉ cần khởi động lại
    if [ "$GW_SRC" -ef "$dir/gateway.py" ]; then
        systemctl restart agv-gateway
        sleep 3
        local health
        health=$(curl -fs -m 5 http://127.0.0.1:9000/_gateway/health || true)
        if [[ "$health" == *'"status":"ok"'* && "$health" != *factories_registered* ]]; then
            echo "== Gateway OK: $health"
            return 0
        fi
        echo "!! Gateway không lên — xem: journalctl -u agv-gateway -n 30 --no-pager"
        exit 1
    fi

    live=$(tr -d '\r' < "$dir/gateway.py" | sha256sum | cut -d' ' -f1)
    if ! grep -q "$live" "$KNOWN" && [ "${FORCE:-}" != "1" ]; then
        echo "!! $dir/gateway.py trên VPS khác mọi bản trong git (có thể đã sửa tay). DỪNG, chưa đổi gì."
        diff <(tr -d '\r' < "$dir/gateway.py") "$GW_SRC" | head -60 || true
        exit 1
    fi

    cp "$dir/gateway.py" "$dir/gateway.py.bak-$TS"
    cp "$GW_SRC" "$dir/gateway.py"
    systemctl restart agv-gateway

    local i body
    for i in $(seq 1 15); do
        sleep 1
        body=$(curl -fs -m 3 http://127.0.0.1:9000/_gateway/health || true)
        if [[ "$body" == *'"status":"ok"'* && "$body" != *factories_registered* ]]; then
            echo "== Gateway OK: $body  (bản cũ: $dir/gateway.py.bak-$TS)"
            return 0
        fi
    done

    echo "!! Gateway mới không lên — khôi phục bản cũ"
    journalctl -u agv-gateway -n 30 --no-pager || true
    cp "$dir/gateway.py.bak-$TS" "$dir/gateway.py"
    systemctl restart agv-gateway
    exit 1
}

run_mobile() {  # $1 = tên container, $2 = image
    docker run -d --name "$1" --restart unless-stopped -p 3001:80 "$2" > /dev/null
}

update_mobile() {
    local name old image="ducmanh1801/agv-mobile:latest"
    name=$(docker ps --filter publish=3001 --format '{{.Names}}' | head -1)
    if [ -z "$name" ]; then
        echo "!! Không thấy container nào đang chạy ở cổng 3001 — DỪNG, chưa đổi gì."
        docker ps
        exit 1
    fi
    old=$(docker inspect -f '{{.Image}}' "$name")
    docker tag "$old" agv-mobile:backup

    # Build xong mới thay container: build lỗi thì app cũ vẫn chạy
    docker build --build-arg API_BASE_URL=https://iot.tot360.com.vn/acs -t "$image" "$APP_SRC"

    docker rm -f "$name" > /dev/null
    if run_mobile "$name" "$image" && sleep 3 && curl -fs -m 5 http://127.0.0.1:3001/ | grep -q '<base href="/mobile/"'; then
        echo "== App web OK (bản cũ giữ ở image agv-mobile:backup)"
        return 0
    fi
    echo "!! App mới không chạy — khôi phục bản cũ"
    docker rm -f "$name" > /dev/null 2>&1 || true
    run_mobile "$name" agv-mobile:backup
    exit 1
}

case "$WHAT" in
    gateway) update_gateway ;;
    mobile)  update_mobile ;;
    all)     update_gateway; update_mobile ;;
    *) echo "Tham số: gateway | mobile | all"; exit 2 ;;
esac
