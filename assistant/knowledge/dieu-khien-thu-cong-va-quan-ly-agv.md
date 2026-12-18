# Quản lý AGV và điều khiển thủ công (web)

Trang **Quản lý AGV** có ba thẻ: **Điều khiển**, **Cấu hình**, **Hàng chờ**. Góc trên hiện số xe online (ví dụ 2/3 online).

## Thêm, đổi tên, xóa xe

Thêm xe mới, đổi tên, chọn loại xe (carry/tow/trailer), chế độ vận hành, xóa xe không dùng nữa (có hộp xác nhận). Tên xe mới đặt tự động theo số thứ tự.

## Thẻ Điều khiển

- **BẬT điều khiển thủ công:** dùng nút hoặc phím ↑ Tiến, ↓ Lùi, ← Rẽ trái, → Rẽ phải, ■ Dừng. Chọn **Lidar khi lái thủ công** (Tự động hoặc bật/tắt) và **Tốc độ** từ Chậm (50) đến Nhanh (255).
- **Chạy thử đến node:** nhập số thẻ (tag) cần dừng; xe chạy tiến, quẹt đúng thẻ thì tự dừng, không phụ thuộc bản đồ/tuyến đã cấu hình.
- **Âm thanh / Đèn:** phát nhạc (Bắt đầu, Xin liễu, Mở cửa, Xin rẽ), dừng/tắt nhạc, bật đèn Vàng hoặc Xanh.
- **Móc hàng:** NÂNG móc / HẠ móc.
- Khi lái tay chỉ nên dùng lúc không có lệnh tự động, tốc độ thấp, có người quan sát. Lái tay **không có bảo vệ** của hệ thống giao thông, vật cản và thang máy.

## Thẻ Cấu hình

- **Bản đồ hoạt động:** xe cần có bản đồ để tính đường; chọn rồi **Lưu bản đồ**.
- **Khả năng lùi:** bật nếu xe chỉ đi một chiều tiến (đầu kéo/rơ-moóc).
- **Chế độ vận hành (xe kéo):** xem tài liệu xe kéo và rơ-moóc.
- **Danh tính MQTT:** tên xe (AGV ID) và tên nhà máy dùng để xe nhận đúng lệnh. Nếu xe bị cài nhầm nhà máy, sửa tại đây rồi lưu.
- **Gán vị trí hiện tại:** chọn node xe thật sự đứng, rồi lưu để hệ thống biết vị trí.
- **Cấu hình WiFi/MQTT:** đưa xe vào chế độ cấu hình (xe khởi động lại, phát WiFi riêng để cấu hình). Chỉ nhân viên kỹ thuật làm; làm xong xe kết nối lại.
- **Thông tin mạng:** địa chỉ mạng xe (nhân viên kỹ thuật dùng).

## Thẻ Hàng chờ

Xem **lệnh hiện tại và hàng chờ** của xe; có **Hủy lệnh đang chạy**, **Hủy toàn bộ hàng chờ**, **Làm mới hàng chờ**.

## Lệnh ngay trên bản đồ theo dõi

Bấm icon xe trên **Bản đồ theo dõi**: gửi xe tới một điểm, về sạc, về khu chờ, dừng, tiếp tục.
