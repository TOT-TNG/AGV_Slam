# Giao lệnh và vận hành xe hàng ngày

## Giao lệnh từ trang "Thực hiện tác vụ"

Vào **Quản lý tác vụ → Thực hiện tác vụ**. Ở đầu trang có các thẻ: **Thực hiện tác vụ**, **Chạy thử nghiệm**, **Lập lịch**, **Đa tổ**.

1. Chọn **AGV** thực hiện và **bản đồ**.
2. Chọn **Loại lệnh**:
   - **Đi tới điểm:** xe chạy tới node/điểm bạn chọn.
   - **Giao hàng:** xe lấy hàng rồi giao tới Tổ đã chọn.
   - **Xe đã có hàng (lệnh dở):** xe đang chở hàng sẵn, bỏ bước lấy hàng, đi thẳng tới điểm giao.
3. Chọn điểm đến trên bản đồ hoặc chọn Tổ, kiểm tra **Lộ trình sẽ thực hiện**, rồi bấm **Bắt đầu nhiệm vụ** và xác nhận **Gửi lệnh**.
4. Nếu xe đang bận, lệnh được **xếp hàng chờ** và tự chạy sau khi xe xong việc hiện tại.

**Đa tổ:** chọn nhiều tổ cần cấp hàng và sắp xếp **thứ tự giao hàng** (kéo thả hoặc dùng mũi tên). Mỗi điểm lấy hàng chỉ dừng lấy một lần trong một lượt, không lùi về lấy lặp lại giữa các tổ.

**Chạy thử nghiệm:** chọn lộ trình bằng cách bấm các node trên bản đồ, kiểu **Loop** (vòng tròn) hoặc **Ping-pong** (đi rồi về), số vòng và thời gian dừng tại mỗi điểm; có nút Bắt đầu, Tạm dừng, Dừng hẳn.

**Lập lịch:** tạo lịch chạy tự động: tên lịch, xe, tác vụ, bản đồ, tổ đích, **mức ưu tiên** (Khẩn cấp, Cao, Bình thường, Thấp, Rất thấp), chế độ lặp (một lần, hàng ngày, lặp lại), giờ hoặc ngày trong tuần. Các lịch đã đặt hiện ở danh sách bên dưới.

## Các nút xác nhận trong lúc xe chạy

Khi xe tới nơi và đứng chờ, trang hiện hộp thoại:
- **HẠ MÓC** (xe kéo): móc xe hàng vào rồi bấm hạ móc, xe sẽ chờ xác nhận.
- **ĐÃ LẤY HÀNG XONG:** khi xe tới điểm lấy hàng, bấm sau khi đã đưa hàng lên xe.
- **ĐÃ GIAO HÀNG XONG:** khi xe tới điểm giao hàng, bấm sau khi đã dỡ hàng xuống.
Không bấm xác nhận thì xe vẫn đứng chờ. Có thể xác nhận bằng nút trên xe hoặc trên web/app, kết quả như nhau.

## Về trạm sạc và về điểm chờ

- **Về trạm / Về sạc:** xe chạy tới trạm sạc còn trống ưu tiên cao nhất và sạc. Xe rơ-moóc/tow có thể ghé điểm thả hàng cố định trước khi về sạc, tùy chế độ vận hành.
- **Về chờ:** xe về điểm chờ (standby). Nếu điểm chờ được cấu hình WAIT_CHARGE thì xe sạc ngay tại đó.
- Khi mọi trạm sạc đều bận, xe được chuyển về điểm chờ thay vì xếp hàng ở cổng trạm.

## Vị trí xe chưa xác nhận

Nếu hệ thống chưa nhận được trạng thái xe, trang hiện khung **VỊ TRÍ AGV CHƯA XÁC NHẬN**: bấm **Ping AGV** để xe tự báo, hoặc chọn node xe thật sự đang đứng rồi bấm **Gán vị trí**. Cần gán đúng vì mọi lộ trình tính từ vị trí này. Có thể chọn **hướng đi đầu tiên** (tiến/lùi) khi bắt đầu.

## Hàng đợi, hủy, dừng khẩn

- **Quản lý hàng chờ:** xem lệnh đang chạy và các lệnh chờ; có **Hủy lệnh đang chạy**, **Xóa hàng chờ**, **HỦY TẤT CẢ (đang chạy + hàng chờ)**.
- **Tiếp tục lệnh dang dở (từ vị trí hiện tại):** dùng khi xe đứng giữa đường sau sự cố, để xe làm nốt lệnh.
- **DỪNG KHẨN CẤP:** dừng xe ngay. Sau đó cần xử lý hiện trường rồi tiếp tục hoặc hủy lệnh.
- Hủy lệnh sẽ gửi lệnh dừng cho xe đang chạy.
- Xe offline: lệnh vẫn nằm trong hàng đợi và được lưu kể cả khi hệ thống khởi động lại.

## Sau khi tới điểm giao hàng

Sau khi bấm **ĐÃ GIAO HÀNG XONG**, xe tự đi lệnh kế tiếp trong hàng đợi (ví dụ về trạm sạc). Xe rời điểm giao theo hướng hợp lý: nếu đường về quay lại đúng node vừa đi vào thì xe đi ngược lại; nếu có đường khác thì đi tiếp. Không cần chọn hướng.

## Theo dõi trên bản đồ

Ở **Bản đồ theo dõi** bấm vào icon xe để xem vị trí, pin, lệnh, đường đi. Có thể chọn xem một tầng hay lưới nhiều tầng; chế độ **Tất cả tầng** hiện mọi tầng cùng lúc. Cảnh báo đỏ quanh xe là lỗi hệ thống tự phát hiện; nội dung cảnh báo hiện ở danh sách bên cạnh và trong bảng chi tiết xe. Cảnh báo tự biến mất khi hết lỗi.
