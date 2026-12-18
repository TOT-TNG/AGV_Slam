# Trợ lý ảo TOT ACS (Mức 1: tra cứu tài liệu)

Dịch vụ nhỏ chạy trên VPS cạnh `cloud_gateway`. Nó chỉ đọc các file `.md` vận hành viết riêng trong `assistant/knowledge/` (và các file nào bạn ghi thêm vào `knowledge.txt`, hiện để trống), tìm đoạn liên quan rồi nhờ Gemini diễn đạt câu trả lời. Từ Mức 2, nó còn xem được tình trạng thật của nhà máy (xe, hàng đợi, lịch sử lệnh, thống kê, thang máy) qua các công cụ **chỉ-đọc**. Từ Mức 3, nó có thể **đề xuất** thao tác; xe chỉ chạy khi người dùng bấm Xác nhận.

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

## Mức 3: đề xuất thao tác (người dùng xác nhận)
- AI **không** tự điều khiển. Khi người dùng yêu cầu rõ ràng ("cho AGV01 về sạc"), AI gọi `propose_action`; máy chủ trợ lý chỉ trả về một đề xuất đã kiểm tra (`action`, `agv_id`, `dest_node`). Trình duyệt hiện **thẻ xác nhận** (kèm trạng thái xe và cảnh báo offline/bận) và chỉ gửi lệnh khi bấm **Xác nhận**.
- 5 thao tác: `send_to_team` (gửi xe tới Tổ N, làm đúng như nút gửi ở Bản đồ theo dõi: xe rơ-moóc/đầu kéo chạy chu trình đủ qua `trailer-roundtrip`, xe khác đi tới node của Tổ rồi dừng; thẻ ghi rõ xe sẽ làm gì), `go_to` (đi tới node rồi dừng), `go_charge` (về sạc), `stop` (dừng khẩn, thẻ màu đỏ), `cancel_all` (hủy lệnh đang chạy + hàng chờ, thẻ màu đỏ). Không có thao tác nào khác (không sửa bản đồ, không xóa xe, không đổi cấu hình, không gom nhiều Tổ).
- Lệnh thật được dựng lại ở `assistant.js` từ các trường đã kiểm tra (tên xe `[A-Za-z0-9_-]`, node là số), không dùng chữ nào của AI. Gọi đúng các API mà trang Bản đồ theo dõi đang dùng; lịch sử lệnh ghi người gửi là "Trợ lý ảo".
- Thẻ hết hạn sau 5 phút, bấm một lần. Máy chủ ghi nhật ký mỗi đề xuất (`journalctl -u agv-assistant | grep "Đề xuất"`).
- Tắt Mức 3: đặt `can_actions: false` trong `assistant.js` (AI sẽ quay lại chỉ xem và chỉ dẫn).
- Lưu ý: ai mở được trang web nhà máy đều có thể dùng nút chat, giống như họ vốn đã dùng được trang Bản đồ theo dõi. Hệ thống hiện chưa có phân quyền theo người dùng cho trợ lý.

## App điện thoại
- Màn hình **Trợ lý ảo** trong app (`MobileApp_TOT/app_tot/lib/assistant_screen.dart`, `services/assistant_service.dart`): cùng dịch vụ và cùng giao thức với web. Công cụ xem dữ liệu và thẻ xác nhận chạy trong app, gọi API nhà máy qua gateway như các màn hình khác. Địa chỉ dịch vụ mặc định `https://iot.tot360.com.vn/assistant`, đổi lúc build bằng `--dart-define=ASSISTANT_URL=...`. Tắt đề xuất thao tác: `AssistantService.actionsEnabled = false`.
- Request có thêm `client`: `web` (mặc định) hoặc `mobile`. Với `mobile`, trợ lý được dặn hướng dẫn theo thao tác trên app và tài liệu `knowledge/dung-tren-app-dien-thoai.md` được ưu tiên; với `web` tài liệu đó bị giảm điểm.
- Khi app điện thoại đổi giao diện/chức năng, cập nhật `knowledge/dung-tren-app-dien-thoai.md` (chỉ ghi những gì có thật trên màn hình).

## TOTO: tên và khuôn mặt
- Trợ lý tên **TOTO**; khung chat chỉ ghi tên đó. Prompt máy chủ dặn xưng là TOTO.
- Khuôn mặt (SVG ở web: `assistant.js`; `CustomPainter` ở app: `lib/widgets/toto_face.dart`) dùng chung bộ biểu cảm: bình thường, vui, suy nghĩ, lắng nghe, nghiêm túc, buồn; tự nháy mắt, liếc, mấp máy môi khi trả lời; logo TOT ở đỉnh đầu xoay chậm và phát sáng khi đang bận. Chạm vào mặt: nháy một mắt.
- Biểu cảm gắn với trạng thái thật, không cần AI quyết định: đang chờ/gọi công cụ → suy nghĩ; trả lời xong → vui + mấp máy môi; có thẻ xác nhận lệnh → nghiêm túc; gõ chữ → lắng nghe; gửi lệnh xong → vui + nháy mắt; lỗi → buồn.
- Tôn trọng chế độ giảm chuyển động của hệ thống (`prefers-reduced-motion` / tắt hoạt ảnh trên điện thoại). Chưa có giọng nói (đọc to/nhận diện giọng).

## TOTO chủ động (bong bóng gợi ý, chỉ có trên web)
- Sau khoảng 20 giây mở trang, TOTO hiện một bong bóng chào ("Xin chào! TOTO có thể giúp gì cho bạn không?"); các lần sau cách 2,5–4 phút hiện một **câu hỏi gợi ý** theo trang đang mở (danh sách `TIPS` trong `assistant.js`). Bấm vào bong bóng = hỏi TOTO đúng câu đó; bấm × để đóng.
- Hạn chế làm phiền: tối đa 6 bong bóng mỗi phiên, đóng 2 lần thì không hiện nữa, không hiện khi khung chat đang mở hoặc TOTO đang trả lời, tự ẩn sau 16 giây.
- Chỉ nên đưa vào `TIPS` những câu mà tài liệu trong `knowledge/` trả lời được (hoặc câu hỏi về tình trạng thật).

## Sổ nhập hàng (chỉ app điện thoại)
- Công cụ `propose_goods_receipt` chỉ bật khi `client=mobile` và `can_actions`. AI chỉ ĐỀ XUẤT các dòng (mã hàng, cỡ, màu, số lượng, thời gian); app dựng lại bảng từ các trường đã kiểm tra (`_clean_receipt`), người dùng bấm "Xác nhận ghi sổ" thì app mới gọi `POST /api/goods-receipts` trên server nhà máy.
- Dữ liệu nằm trong bảng `goods_receipts` của server nhà máy (tạo tự động khi dùng lần đầu); màn "Nhận Hàng" của app đọc qua `GET /api/goods-receipts` (nhóm theo mã hàng, có tổng).

## Web và app biết kiến thức của nhau
- Cả hai nền tảng dùng chung một kho tài liệu. Mỗi đoạn gửi cho mô hình được gắn nhãn nền tảng ("WEB" hoặc "APP ĐIỆN THOẠI"); `CLIENT_LINE` dặn mô hình trả lời theo nền tảng người dùng đang dùng trước, nhưng vẫn nói cách làm trên nền tảng kia, và nói rõ việc nào chỉ làm được trên một nền tảng.
- Tìm kiếm ưu tiên nhẹ nền tảng đang dùng; câu hỏi nói rõ "trên app"/"trên web" thì theo câu hỏi; luôn cố giữ ít nhất một đoạn của mỗi nền tảng nếu đủ liên quan (`KnowledgeBase.search`).
- Thêm tài liệu mới: nếu việc đó chỉ có ở một nền tảng, hãy có một đoạn ở phía kia nói rõ "chỉ có trên …" (ví dụ mục sổ nhập hàng trong `faq.md`).

## Bong bóng báo lỗi xe (web và app)
- Trình duyệt (assistant.js) và app (assistant_fab.dart) đọc trường `alert` của `GET /api/execute/agv-list` mỗi 10 giây (chỉ khi trang/app đang mở); không cần sửa server, và không gửi gì lên dịch vụ trợ lý cho tới khi người dùng bấm vào bong bóng để hỏi.
- Mỗi lần lỗi (`agv|kind|since`) chỉ báo một lần mỗi phiên; mất kết nối (OFFLINE) chỉ báo khi xe đang online rồi mất, cách nhau tối thiểu 10 phút mỗi xe.

## TOTO chỉ chỗ trên giao diện (propose_guide)
TOTO có thể đề xuất dẫn người dùng tới đúng trang/ô cấu hình (chỉ chỉ chỗ, không đổi dữ liệu; người dùng phải bấm nút). Chỉ có trên web.

- **Nguồn duy nhất của danh sách đích:** `Web_UI/glass_app/guide_targets.json` (~94 đích: ô node/đường trên bản đồ, nút lưu/tầng, các ô của Quản lý AGV, Thang máy & Cửa, Thực hiện tác vụ, Tạo/Danh sách tác vụ, Cài đặt, Mô phỏng, Nhật ký, Thống kê, và các trang). `assistant.py` đọc thẳng file này (không đọc được thì tính năng tự tắt); trình duyệt dùng bản sao nằm giữa `// GUIDE:BEGIN` và `// GUIDE:END` trong `assistant.js`.
- **Thêm / sửa một đích:** sửa JSON (`id`, `page`, `kind` node/edge cho bản đồ, `el`, `bulk`, `need` nhắc điều kiện, `pre` bước mở thẻ/tab như `{"click": "<id nút>"}` hoặc `{"call": "<tên hàm>", "arg": ...}`), rồi chạy `python -I assistant/sync_guide.py` (cập nhật assistant.js) và `python -I assistant/check_guide.py` (báo lỗi nếu ô/hàm không còn trong trang, hoặc assistant.js lệch JSON). Máy chủ trợ lý chỉ cần `git pull` và chạy lại `update_assistant.sh`.
- Với đích không cần chọn node/đường, sau khi được dẫn sang trang khác TOTO **tự chỉ** (thử lại tới ~8 giây); nếu còn thiếu điều kiện (ví dụ phải mở bảng của một xe) thì hiện nhắc nhỏ kèm nút "Chỉ cho tôi".

## Rà soát cấu hình, chẩn đoán lỗi, phản hồi (TOTO)
- **check_config** (công cụ chỉ-đọc, chạy ở trình duyệt): `Web_UI/glass_app/assistant_check.js` đọc bản đồ/xe/thang từ máy chủ nhà máy (GET) rồi kiểm tra bằng quy tắc cố định (xe chưa gán bản đồ, bản đồ đứt mạng, đường một chiều bẫy xe, node trơ, trùng tên, thiếu trạm sạc, cửa/thang chưa khai báo). Mỗi vấn đề có `chi_cho` = mã trong `guide_targets.json` để TOTO đề nghị chỉ chỗ sửa. Thêm quy tắc mới: sửa `checkMap`/`run` trong file đó và thêm ca thử.
- **diagnose_agv** (chỉ-đọc): gom trạng thái, cảnh báo, hàng đợi, lệnh gần đây, 25 dòng nhật ký nhắc tới xe; IP/mật khẩu bị thay `[ip]`/`[ẩn]` trước khi gửi lên. Nút **Hỏi TOTO** trên thẻ cảnh báo (trang Thực hiện tác vụ) gọi `window.TOTO_ASK(...)`.
- **Phản hồi 👍/👎**: trình duyệt gửi `POST /feedback` (cần nginx cho đi qua cùng tiền tố với `/ask`). Ghi vào `assistant/feedback/feedback.jsonl` trên VPS (không vào git, không lưu IP, giới hạn tần suất và dung lượng). **Không tự đưa vào kho kiến thức.** Quản trị viên duyệt bằng: `python -I assistant/review_feedback.py list | show <id> | promote <id> | reject <id> | stats`. `promote` ghi vào `knowledge/phan-hoi-ky-su.md` (chặn nội dung giống IP/mật khẩu/khóa; `--force` để bỏ qua), trợ lý tự nạp lại; nhớ commit file đó nếu muốn giữ.
- **Thực hành**: tài liệu `knowledge/thuc-hanh-voi-mo-phong.md` + gợi ý "Hướng dẫn mình thực hành với mô phỏng" trên trang Mô phỏng Fleet.
- **Sau khi hủy lệnh** (`cancelReport` trong `assistant.js`): trình duyệt bọc `fetch` để nhận biết `DELETE /api/execute/cancel-all|cancel-running/{xe}` thành công, rồi đọc `agv-list` + `history` (có `session_id`) để dựng thẻ "đã xong / đang dở / chưa chạy" và vị trí xe (xe SLAM: node gần nhất theo `x,y` thực). Đề xuất làm tiếp chỉ gồm go_to / go_charge / go_wait, gửi qua `dispatch` khi người dùng bấm Xác nhận. Công cụ cho mô hình: `get_cancel_summary`. Phía máy chủ nhà máy: `agv-list` thêm `x,y,theta,carrying` cho xe SLAM; `history` thêm `session_id,session_label`.
