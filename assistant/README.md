# Trợ lý ảo TOT ACS (Mức 1: tra cứu tài liệu)

Dịch vụ nhỏ chạy trên VPS cạnh `cloud_gateway`. Nó chỉ đọc các file `.md` vận hành viết riêng trong `assistant/knowledge/` (và các file nào bạn ghi thêm vào `knowledge.txt`, hiện để trống), tìm đoạn liên quan rồi nhờ Gemini diễn đạt câu trả lời. Từ Mức 2, nó còn xem được tình trạng thật của nhà máy (xe, hàng đợi, lịch sử lệnh, thống kê, thang máy) qua các công cụ **chỉ-đọc**. Nó **không** điều khiển xe.

## Cập nhật kiến thức
Sửa/ thêm file `.md`, commit, rồi trên VPS: `cd ~/AGV_Slam && git pull`. Trợ lý tự nạp lại (không cần khởi động lại).
**Chỉ đưa tài liệu vận hành.** Tài liệu thiết kế, giao thức, kiến trúc, cơ sở dữ liệu là tài liệu mật — không đưa vào kho (nội dung được gửi tới Google khi trả lời). Cũng không đưa mật khẩu, token, khóa API, thông tin khách hàng.

## Cài lần đầu trên VPS
```bash
cd ~/AGV_Slam && git pull
bash assistant/update_assistant.sh        # tạo venv, service agv-assistant, file /etc/agv-assistant.env
sudo nano /etc/agv-assistant.env          # điền GEMINI_API_KEY=... (khóa tạo ở Google AI Studio)
sudo systemctl restart agv-assistant
curl -s http://127.0.0.1:9100/health      # key_configured phải là true
```
Thêm vào nginx — cùng file và cùng `server` (443) đang chứa `location ^~ /acs/` (trên VPS này là `~/tng-infra/nginx/conf/dashboard.conf`, nginx chạy trong Docker). **Đừng tạo server block mới.**
```nginx
# AGV Assistant
location ^~ /assistant/ {
    proxy_pass         http://172.18.0.1:9100/;      # cùng địa chỉ host như đang dùng cho /acs/ (:9000); dấu / cuối bỏ tiền tố /assistant
    proxy_set_header   Host              $host;
    proxy_set_header   X-Real-IP         $remote_addr;
    proxy_set_header   X-Forwarded-For   $proxy_add_x_forwarded_for;
    proxy_read_timeout 60s;
}
```
Rồi: `docker exec nginx nginx -t && docker exec nginx nginx -s reload`.

Cổng 9100 phải lắng nghe ở địa chỉ mà container nginx với tới được (`ASSISTANT_BIND=0.0.0.0` trong `/etc/agv-assistant.env`, script tự thêm). Nên chặn 9100 từ bên ngoài bằng tường lửa.

### Kiểm tra từng chặng khi trình duyệt báo "không kết nối được trợ lý"
1. Trên VPS: `curl -s http://127.0.0.1:9100/health` → phải ra JSON `"status":"ok"` và `key_configured: true`.
2. Trên VPS: `curl -s http://172.18.0.1:9100/health` → nếu lỗi, dịch vụ đang chỉ lắng nghe 127.0.0.1 (xem `ASSISTANT_BIND`).
3. Từ máy bất kỳ: `curl -s https://iot.tot360.com.vn/assistant/health` → phải ra cùng JSON đó. Nếu ra trang web HTML (Nuxt "TNG Dashboard") nghĩa là nginx chưa có `location ^~ /assistant/` hoặc chưa reload.
Máy chủ nhà máy có 1 hay 2 card mạng không liên quan: chỉ trình duyệt của người dùng gọi tới VPS, nên máy đang mở web cần ra được internet.

## Cập nhật code lần sau
`cd ~/AGV_Slam && git pull && bash assistant/update_assistant.sh`

## Thử cục bộ (không gọi model)
```bash
cd assistant && python -m venv .venv && .venv/bin/pip install -r requirements.txt
ASSISTANT_PROVIDER=echo .venv/bin/uvicorn assistant:app --port 9100
curl -s localhost:9100/ask -H 'content-type: application/json' -d '{"question":"Thêm AGV mới thế nào?"}'
```

## Biến cấu hình (`/etc/agv-assistant.env`)
Xem phần đầu `assistant.py`: `GEMINI_API_KEY`, `GEMINI_MODEL` (đổi khi Google đổi tên model), giới hạn mỗi IP và trần mỗi ngày để không cạn hạn mức miễn phí.

## Mức 2: xem tình trạng thật (chỉ đọc)
- Công cụ chạy **trong trình duyệt của người dùng** (đang ở mạng nhà máy): trợ lý trên VPS chỉ nói "cần xem X", trình duyệt tự gọi API chỉ-đọc của nhà máy rồi gửi kết quả đã lược bớt lên. VPS không cần khóa gateway hay đường vào nhà máy.
- Danh sách công cụ: `get_fleet_status`, `get_agv_queue`, `get_recent_commands`, `get_task_stats`, `get_elevators` (khai báo ở `assistant.py`, cài đặt ở `Web_UI/glass_app/assistant.js`). Tất cả chỉ GET. Không có công cụ nào gửi/hủy/sửa lệnh.
- Dữ liệu gửi lên bị lược: bỏ địa chỉ IP/cổng và tên người thao tác; mỗi kết quả tối đa ~7000 ký tự; tối đa 3 vòng gọi công cụ cho một câu hỏi.
- Dữ liệu này (tên xe, node, pin, cảnh báo, ghi chú lệnh) được gửi tới Google khi trợ lý trả lời. Bậc miễn phí có thể dùng nó để cải thiện sản phẩm; nếu không chấp nhận, chuyển sang bậc trả phí hoặc tắt Mức 2 bằng cách đặt `can_tools: false` trong `assistant.js`.
- App điện thoại chưa có (cần cài đặt công cụ tương tự phía Flutter, gọi qua gateway).
