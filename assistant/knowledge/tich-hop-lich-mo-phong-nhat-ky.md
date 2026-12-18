# Tích hợp hệ thống ngoài, lập lịch, mô phỏng, nhật ký, thống kê

## Cài đặt → Tích hợp hệ thống (WMS / ERP / MES)

Cho phép hệ thống ngoài giao lệnh cho xe và nhận kết quả:
- **Thêm kết nối:** đặt tên, loại hệ thống, **chiều giao tiếp** (hai chiều / chỉ nhận lệnh / chỉ gửi kết quả), bật/tắt.
- **Nhận lệnh (Inbound):** hệ thống ngoài gửi lệnh tới một địa chỉ riêng, xác thực bằng khóa API do hệ thống tự tạo (giữ kín, không gửi lên chat). Có thể đặt **bản đồ mặc định** và **xe mặc định** nếu hệ thống ngoài không chỉ định. Lệnh gồm: mã xe, điểm đến, bản đồ, mã đơn bên ngoài, ghi chú và (tùy chọn) thông tin hàng như mã sản phẩm, số lượng, đơn vị, số lô. **Field mapping** dùng để đổi tên trường của hệ thống ngoài cho khớp.
- **Gửi kết quả (Outbound / callback):** khi lệnh **hoàn thành / thất bại / đã hủy**, hệ thống tự gọi địa chỉ callback của bạn kèm loại sự kiện, mã lệnh, xe, điểm đến, trạng thái, người thao tác và thông tin hàng. Chọn kiểu xác thực (Bearer, Basic, API Key header hoặc không).
- **Lịch sử gọi API:** xem thời gian, chiều, sự kiện, mã HTTP để tìm lỗi kết nối.

## Cài đặt → Kết nối Broker

Chọn kết nối cục bộ hay đám mây, kiểm tra kết nối, đặt **tên nhà máy**. Chỉ quản trị viên/kỹ thuật thay đổi.

## Mô phỏng Fleet

Chạy đội xe **ảo** để thử bản đồ và quy trình, tách riêng hoàn toàn khỏi hệ thống thật nên không ảnh hưởng xe và dữ liệu thật.
- Chọn **bản đồ** (lấy node/đường từ bản đồ thật), **loại xe mô phỏng** (kéo, rơ-moóc, chở hoặc hỗn hợp), **số xe ảo**, **thời gian chạy** (0 = vô hạn tới khi bấm Dừng).
- **Chế độ 1 – Chạy tự nhiên:** hệ thống tự sinh tác vụ liên tục. **Chế độ 2 – Giao lệnh:** xe đứng yên, chỉ chạy khi bạn gửi lệnh (bấm icon xe trên bản đồ).
- Có thể trộn nhiều loại xe và chọn vị trí xuất phát theo loại.
- Bảng kết quả: số lần va chạm, số lần kẹt hơn 5 phút, lần gặp nhau ở ngã tư, danh sách sự cố gần đây, trạng thái từng xe. Dùng để phát hiện bản đồ dễ kẹt trước khi chạy thật.

## Nhật ký

- **Lịch sử hoạt động:** bảng lệnh với tên quy trình, xe, điểm đến, thời gian giao/hoàn thành, trạng thái, người gửi; lọc theo xe, trạng thái hoặc từ khóa.
- **Logs:** nhật ký hệ thống trực tiếp (LIVE), có **Tự cuộn**, đếm số dòng, **Xóa view** (chỉ xóa màn hình, không xóa log). Tìm nguyên nhân sự cố ở đây.

## Thống kê và Trang chủ

- **Trang chủ:** sáu ô chỉ số, biểu đồ theo ngày, phân bố trạng thái, thẻ trạng thái từng xe, tự làm mới 10 giây.
- **Thống kê:** chọn khoảng thời gian (tuần, tháng, quý, năm, tùy chỉnh) và xe: nhiệm vụ hoàn thành, thất bại/hủy, thời gian trung bình, điểm đến phổ biến.
