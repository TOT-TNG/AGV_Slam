# Thang máy và cửa tự động

## Xe đi nhiều tầng bằng thang máy

Xe tự đi giữa các tầng khi điểm đến ở tầng khác; không cần thao tác. Quy trình tự động:
1. **Đặt thang:** xe xếp hàng chờ thang (các xe vào thang theo thứ tự đặt, không chen nhau).
2. **Tới điểm chờ ngoài thang:** khi tới lượt, xe đi tới node chờ cạnh cửa thang và **gọi thang**.
3. **Thang tới tầng, mở cửa:** xe được phép **vào**, đi qua các node mở cửa/lidar rồi dừng đúng thẻ cabin.
4. **Thang chạy** tới tầng đích, mở cửa: xe được phép **ra** (đi ra qua cạnh cửa tương ứng; thường lùi ra nếu cửa vào và ra cùng cạnh, đi thẳng nếu cửa đối diện).
5. Xe qua **mốc thoát** thì hệ thống **nhả thang** cho xe kế tiếp.

Trong lúc đó vùng quanh thang bị **khóa**: xe khác phải chờ, không vào cabin hoặc hành lang cho tới khi xe trước đã ra.

Nếu thang lỗi hoặc xe mất mạng trong cabin, lệnh **không bị mất**; thang hoạt động lại hoặc xe online lại thì xe tự đi tiếp. Vì thế xe có thể hiện offline khi ở trong cabin kín, đó là bình thường.

## Trang "Thang máy & Cửa"

- Theo dõi **trạng thái từng thang**: tầng, cửa mở/đóng, online/offline, thông điệp gần nhất.
- **Danh mục thang:** khai báo thang để chọn khi vẽ bản đồ. Mã thang trong danh mục phải khớp mã thiết bị thang thật.
- **Điều khiển thang** (dùng khi bảo trì/kiểm tra): *Đưa tới tầng*, *Chỉ gọi tầng*, *Giữ cửa mở* (1–60 phút, hết giờ tự đóng), *Thả & đóng cửa*, *Đóng nhanh cửa ngay*, *Reset master*.
- **Cửa tự động:** nhập số cửa rồi bấm **MỞ cửa** / **ĐÓNG cửa**, không cần có xe.
- **Bộ gọi ngoài sảnh:** giả lập người bấm nút gọi thang tại một tầng, có nút **Reset bộ gọi**.
- **Nâng cao: chạy thử một chuyến xe đi thang** (xem mục thử bên dưới).

## Thiết lập trên bản đồ

- Mỗi tầng một node **Elevator**, cùng chọn một thang trong danh mục; mỗi tầng chỉ một node cho một thang.
- Thang thật thường có **một thẻ RFID trong cabin, cùng số ở mọi tầng**: vẽ node Elevator ở mỗi tầng rồi nhập **cùng số thẻ cabin** cho các node phụ (node có đúng số thẻ này là node chính, để ô trống). Khi lưu, các node gộp thành một.
- Khai báo **cạnh có cửa của cabin ở từng tầng** (Bắc/Đông/Nam/Tây trong một khung cố định nhìn từ trên xuống). Cửa ra cùng cạnh cửa vào: xe lùi ra; đối diện: xe đi thẳng xuyên cabin; vuông góc: xe quay 90° trong cabin rồi ra (xe không lùi/quay được thì không đi được cặp cửa này).
- **Vai trò node quanh thang**: điểm chờ/thoát; node MỞ CỬA (xe chờ cabin mở cửa); node BẬT LIDAR DÀI; node TẮT LIDAR (sát cabin). Thứ tự đúng trên đường vào: *Mở cửa → Bật lidar dài → Tắt lidar → cabin*. Xe luôn TIẾN vào và LÙI ra (nếu cửa cùng cạnh).
- Đặt **mốc thoát** ngoài hành lang dẫn vào thang để hệ thống biết khi nào nhả thang cho xe kế.

## Cửa tự động (cổng)

- Đặt node loại **Door** ở hai bên cửa, nhập **cùng một số thứ tự cửa** cho đúng hai node. Xe tới node nào trước thì xin mở cửa, qua node còn lại thì cửa tự đóng.
- Có tùy chọn bật lidar dài khi cửa mở hẳn.
- Khi cửa lỗi: xe đứng chờ trước cửa. Dùng trang **Thang máy & Cửa** để mở/đóng cửa thủ công kiểm tra.

## Cách thử thang máy và cửa

Xem câu hỏi "Làm sao thử thang máy và cửa tự động mà không cần cho xe chạy thật?" trong Câu hỏi thường gặp. Tóm tắt: dùng trang Thang máy & Cửa; thử cửa bằng MỞ/ĐÓNG; thử thang bằng *Đưa tới tầng*; thử trọn một chuyến bằng *Chạy thử 1 chuyến* (chọn cách biết thang đã tới: cảm biến tầng, tự nhìn rồi bấm xác nhận, hoặc tự tính theo thời gian).

## Sự cố hay gặp

- **Xe đứng chờ ở ngoài thang rất lâu:** xem trạng thái thang và thông điệp; có thể xe khác đang giữ thang hoặc cabin đang ở tầng khác. Khi thang rảnh xe sẽ được gọi.
- **Xe vào thang rồi không ra:** thang chưa mở cửa ở tầng đích hoặc thang báo lỗi; xử lý thang trước.
- **Xe lái tay vào thang:** không dùng lái tay trong vùng thang. Lái tay không biết cabin ở tầng nào và không dừng đúng thẻ cabin, có thể đâm vào thành thang. Chỉ lái tay ngoài vùng thang, hoặc bảo đảm cabin đang mở cửa đúng tầng xe đứng.
- **Cảm biến thang báo mâu thuẫn** (ví dụ cửa đóng nhưng thang báo mở): báo quản trị viên/nhân viên kỹ thuật kiểm tra cảm biến tầng và cửa của thang.
