# Xử lý sự cố khi vận hành (dành cho người vận hành)

Chỉ gồm thao tác trên giao diện. Sự cố phần cứng, mạng hoặc cần can thiệp kỹ thuật: liên hệ quản trị viên hệ thống.

## Xe không nhận hoặc không chạy lệnh

1. Mở **Trang chủ** hoặc **Quản lý AGV** xem xe đang **Online** hay **Offline**. Xe Offline thì lệnh vẫn được giữ trong hàng đợi và xe sẽ làm tiếp khi online lại.
2. Mở **Bản đồ → Bản đồ theo dõi**, bấm vào xe: xem vị trí (node hiện tại), pin, lệnh đang chạy và có cảnh báo đỏ hay không.
3. Mở **Nhật ký → Lịch sử hoạt động**, tìm lệnh vừa gửi: trạng thái là Đang chờ, Đang chạy, Hoàn thành, Thất bại hay Đã hủy.
4. Nếu lệnh **Thất bại**, mở **Nhật ký → Logs** quanh thời điểm đó để đọc nguyên nhân.

## Xe có cảnh báo đỏ trên bản đồ

Cảnh báo đỏ là lỗi hệ thống tự phát hiện (ví dụ mã lỗi do xe báo, kẹt đường, nguy cơ va chạm). Bấm vào xe để đọc nội dung cảnh báo, xử lý tại hiện trường (kiểm tra vật cản, nút dừng khẩn cấp, vị trí xe) rồi đưa xe về trạng thái bình thường. Cảnh báo còn lặp lại thì ghi lại thời điểm, tên xe, chụp màn hình rồi báo quản trị viên.

## Xe offline

Lệnh đã giao không bị mất: được giữ trong hàng đợi, kể cả khi hệ thống khởi động lại. Khi xe online lại, nó tiếp tục làm các lệnh còn lại. Nếu xe offline lâu, kiểm tra nguồn và Wi-Fi của xe tại hiện trường.

## Xe đi nhiều tầng bị kẹt ở thang máy

Mở **Thang máy & Cửa** xem trạng thái thang và thông điệp gần nhất. Xử lý thang trước; khi thang hoạt động lại xe tự đi tiếp, không cần gửi lại lệnh.

## Xe không đi vào một khu vực

Có thể node đó chỉ cho phép một số loại xe nhất định. Kiểm tra **loại AGV được phép** trong cấu hình node ở **Bản đồ → Tạo bản đồ**.

## Không thấy khu vực (hình khối) trên bản đồ theo dõi hoặc điện thoại

Khu vực chỉ hiện sau khi bản đồ đã được **Lưu** từ trình chỉnh sửa. Mở **Bản đồ → Tạo bản đồ**, vẽ lại các khu vực nếu cần rồi bấm **Lưu**. Trên điện thoại, mở lại màn hình bản đồ sau khi lưu.

## Số liệu trang chủ hoặc Thống kê trống

Trang chủ hiển thị số liệu của tháng này; nếu tháng này chưa có nhiệm vụ nào thì hiển thị cả năm. Trang **Thống kê** cho chọn khoảng thời gian và từng xe. Biểu đồ so sánh hiệu suất AGV hiện chưa có dữ liệu thời gian online/offline nên có thể hiển thị "Không có dữ liệu".

## Xe tới điểm chờ nhưng không sạc

Điểm chờ chỉ sạc khi node đó có **Hành động khi đến nơi = WAIT_CHARGE** và bản đồ đã được **Lưu** (đúng bản đồ, đúng node). Mở **Nhật ký → Logs** xem dòng của node: phải thấy sạc (WAIT_CHARGE); nếu thấy chờ hệ thống (WAIT_SYS) nghĩa là cấu hình chưa được lưu. Chi tiết xem tài liệu cấu hình node.

## Xe đứng yên giữa đường, lệnh không chạy tiếp

1. Xem cảnh báo đỏ và pin của xe trên bản đồ; kiểm tra có vật cản không (xe gặp vật cản sẽ dừng chờ).
2. Nếu xe online nhưng không đi dù hệ thống gửi lại lệnh nhiều lần, hệ thống đặt cảnh báo "nghi xe không thực hiện kế hoạch": kiểm tra xe có đang ở chế độ thủ công/dừng khẩn không, bật lại chế độ tự động.
3. Dùng **Tiếp tục lệnh dang dở** để xe làm nốt lệnh, hoặc **Hủy lệnh đang chạy** rồi gán lại vị trí đúng và giao lệnh mới.

## Xe đi sai hướng hoặc không quay ra như mong đợi

Kiểm tra **vị trí xuất phát** và hướng đi đầu tiên (tiến/lùi) đã chọn đúng chưa, và cấu hình **hướng tiếp cận** của node cụt/điểm chờ. Nếu xe không biết mình đang ở đâu, dùng **Gán vị trí** rồi giao lệnh lại.

## Xe va chạm hoặc lao qua thẻ khi lái tay

Lái tay không có bảo vệ giao thông, vật cản và thang máy, tốc độ mặc định cao. Dừng xe ngay bằng nút ■ Dừng, không lái tay trong vùng thang máy, hạ tốc độ về mức chậm, và có người quan sát. Sau đó gán lại vị trí xe cho đúng.

## Thang máy kẹt hoặc cảm biến báo mâu thuẫn

Xem tài liệu thang máy. Xe offline trong cabin không làm mất lệnh. Cảm biến tầng/cửa báo mâu thuẫn cần nhân viên kỹ thuật kiểm tra thiết bị.

## Khi báo sự cố cho quản trị viên

Gửi kèm: thời điểm xảy ra, tên xe, node xe đang đứng, nội dung cảnh báo (nếu có), ảnh chụp màn hình và dòng liên quan trong **Logs**.
