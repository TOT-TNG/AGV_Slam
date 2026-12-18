# Các trang của giao diện web (bản mới, dạng kính)

Menu bên trái gồm các mục dưới đây. Góc trên bên phải mọi trang có nút đổi **ngôn ngữ** (VI/EN) và công tắc **sáng/tối**. Bấm **Ctrl + K** để tìm nhanh.

## Trang chủ

Tổng quan hệ thống: sáu ô chỉ số (tổng nhiệm vụ, hoàn thành, thất bại, đã hủy, đang chạy, thời gian trung bình mỗi lệnh), biểu đồ nhiệm vụ theo ngày (chọn Tháng này / 7 ngày / Năm này), vòng phân bố trạng thái và thẻ trạng thái từng AGV (online/offline, vị trí node, pin). Dữ liệu tự làm mới mỗi 10 giây. Nếu tháng này chưa có nhiệm vụ nào, số liệu hiển thị của cả năm.

## Bản đồ

### Tạo bản đồ
Trình chỉnh sửa bản đồ. Đặt **node**, nối bằng **đường** (có hướng một chiều/hai chiều, đường cong), cấu hình loại node (trạm sạc, chờ, giao hàng, thang máy...), nhiều **tầng** trong một bản đồ. Công cụ **Khu vực** (phím K) vẽ hình khối có chữ để đánh dấu vùng (chữ nhật, tròn, đa giác); khu vực chỉ để hiển thị và luôn nằm dưới đường và node nên không che node. Chọn nhiều khu vực bằng **Ctrl + bấm**, sau đó bấm chuột phải để **căn ngang / căn dọc** (theo khu vực chọn đầu tiên), hoặc đưa lên trên cùng / xuống dưới cùng. Với node: chọn nhiều node rồi bấm chuột phải để căn ngang/dọc. Nhớ **Lưu** trước khi rời trang. Muốn thấy khu vực trên bản đồ theo dõi và trên ứng dụng điện thoại, bản đồ phải được lưu sau khi vẽ.

### Bản đồ theo dõi
Xem xe di chuyển theo thời gian thực. Bấm vào **icon xe** để xem đường đi, trạng thái chi tiết (pin, vị trí, lệnh đang chạy) và gửi xe tới điểm, đi sạc, về khu chờ, dừng hoặc tiếp tục. Chọn bản đồ ở thanh trên; bản đồ nhiều tầng có thể xem từng tầng hoặc lưới nhiều tầng. Cảnh báo đỏ trên xe là lỗi hệ thống tự phát hiện.

## Quản lý tác vụ

- **Tạo tác vụ**: dựng quy trình (workflow) từ các bước (Đi đến điểm, Sạc pin, Về khu chờ, Chờ tại chỗ). Quy trình không chứa điểm đến; điểm đến chọn khi giao lệnh thật.
- **Danh sách tác vụ**: các quy trình đã lưu; tìm kiếm, sửa tên, xóa (có hộp xác nhận).
- **Thực hiện tác vụ**: chọn xe, chọn quy trình, xác nhận và gửi lệnh.
- **Mô phỏng Fleet**: chạy đội xe ảo để thử nghiệm, tách riêng khỏi hệ thống thật nên không ảnh hưởng dữ liệu thật.

## Quản lý AGV

Thêm xe mới, đổi tên, chọn loại xe và chế độ vận hành, xóa xe không còn dùng (có hộp xác nhận). Tên xe mới được đặt tự động theo số thứ tự.

## Thang máy & Cửa

Theo dõi trạng thái từng thang và cửa, thông điệp gần nhất; khai báo thang trong danh mục để chọn khi vẽ bản đồ.

## Nhật ký

- **Lịch sử hoạt động**: từng lệnh đã chạy với xe thực hiện, điểm đến, thời gian giao/hoàn thành, trạng thái, người gửi. Lọc bằng nút trạng thái và ô tìm kiếm.
- **Logs**: nhật ký hệ thống để tìm nguyên nhân sự cố.

## Cài đặt

- **Tích hợp hệ thống**: kết nối WMS/ERP/MES (khóa API, callback, ánh xạ trường dữ liệu).
- **Kết nối Broker**: chọn kết nối cục bộ hay đám mây, kiểm tra kết nối, đặt tên nhà máy.

## Thống kê

Chọn khoảng thời gian (tuần, tháng, quý, năm, tùy chỉnh) và AGV: nhiệm vụ hoàn thành, thất bại/hủy, thời gian trung bình, điểm đến phổ biến.

## Trợ giúp

Câu hỏi thường gặp theo nhóm, ô tìm kiếm, bảng giải thích trạng thái.

## Trợ lý ảo TOTO

TOTO là trợ lý ảo của hệ thống. Nút tròn có hình khuôn mặt robot ở góc phải dưới các trang. Hỏi cách dùng hệ thống, hoặc hỏi về tình trạng hiện tại ("xe nào đang chạy", "xe nào pin thấp", "hôm nay lệnh nào thất bại", "thang máy đang ở đâu"). Trợ lý không tự điều khiển xe. Khi bạn yêu cầu rõ ràng (ví dụ "gửi AGV04 tới Tổ 3 lấy hàng", "cho AGV01 về sạc", "cho AGV02 đi tới node 12", "dừng khẩn AGV01", "hủy hết lệnh của AGV01"), trợ lý chỉ đề xuất và hiện một thẻ **Xác nhận**; xe chỉ chạy khi bạn bấm **Xác nhận**, bấm **Bỏ qua** thì không gửi gì. Các thao tác phức tạp hơn (tạo lệnh nhiều bước, sửa bản đồ) làm ở trang tương ứng.

Khi có xe **báo lỗi về server** (ví dụ dừng khẩn, lỗi firmware, vi phạm vùng an toàn, kẹt không rõ lý do, lỗi móc) hoặc một xe đang online bỗng **mất kết nối**, TOTO tự hiện một **bong bóng đỏ "TOTO · XE BÁO LỖI"** phía trên nút tròn, nêu xe nào và lỗi gì (nút TOTO cũng lắc lên). Bấm vào bong bóng để hỏi TOTO "xe đang báo lỗi gì và nên làm gì"; bấm **×** để đóng. Mỗi lần lỗi xảy ra chỉ báo một lần; xe vốn đang offline từ trước thì không báo. Nếu khung chat đang mở thì cảnh báo hiện ngay trong khung chat. Thông báo này có cả trên app điện thoại.

### TOTO chỉ chỗ trên giao diện (trên web)

Khi bạn hỏi **"... ở đâu / mở chỗ nào / làm sao tìm"** một mục cấu hình (ví dụ cấu hình lidar, hành động khi đến nơi, hướng tiếp cận, tốc độ đường, số cửa tự động) hoặc một trang (Quản lý AGV, Thang máy & Cửa, Nhật ký...), TOTO giải thích bằng chữ rồi hiện một thẻ **"Mình chỉ cho bạn nhé"** với nút **Chỉ cho tôi** (hoặc **Đưa tôi tới đó** nếu ở trang khác) và **Bỏ qua**. Chỉ khi bạn bấm nút thì mới có gì xảy ra:

- **Ở ngay trang Bản đồ, đang chọn một node hoặc một đường:** bảng thuộc tính cuộn tới đúng ô và ô được viền cam nhấp nháy vài giây. TOTO **chỉ chỉ chỗ**, không đổi giá trị, không bấm Lưu, không tạo hay xóa node nào, và không tải lại trang nên **không mất thay đổi chưa lưu**.
- **Chưa chọn gì:** TOTO nhắc bạn bấm chọn một node hoặc đường **có sẵn** trên bản đồ (không cần tạo mới) rồi bấm lại nút.
- **Chọn nhiều node/đường:** TOTO chỉ ô trong phần chỉnh hàng loạt và nhắc rằng thay đổi ở đó áp cho tất cả phần tử đã chọn.
- **Ô đang ẩn:** một số ô chỉ hiện theo điều kiện (ví dụ ô lidar và hướng rẽ chỉ hiện khi "Tương thích AGV" của node là RFID hoặc BOTH; ô số cửa chỉ hiện khi loại vị trí là Door). TOTO nói rõ điều kiện đó thay vì chỉ vào ô không có.
- **Ở trang khác:** nút đưa bạn sang trang cần tới. Nếu bản đồ đang có thay đổi chưa lưu, thẻ cảnh báo trước khi rời trang. Sau khi sang trang bản đồ, một ô nhắc nhỏ hiện ra để bạn chọn một phần tử rồi bấm nút chỉ ô.

**Các mục TOTO chỉ được (ngoài bản đồ):** nút Lưu / chọn bản đồ / thêm tầng; Quản lý AGV (thêm xe, bật điều khiển thủ công, tốc độ lái tay, chạy thử đến node, móc hàng, bản đồ hoạt động, khả năng lùi, chế độ xe kéo, gán vị trí, WiFi/MQTT, hàng chờ); Thang máy & Cửa (khai báo thang, mở/đóng cửa, đưa thang tới tầng, giữ cửa, chạy thử một chuyến); Thực hiện tác vụ (quy trình, chạy thử nghiệm, lập lịch, đa tổ); Tạo tác vụ; Cài đặt (thêm kết nối, kết nối broker, tên nhà máy); Mô phỏng Fleet; Nhật ký; Thống kê. Với các ô cần mở bảng của một xe hoặc chọn một thang, TOTO nhắc bạn làm bước đó trước rồi bấm lại nút.

Tính năng này chỉ có trên web, chưa có trên app điện thoại.

### TOTO rà soát cấu hình, chẩn đoán lỗi và nhận phản hồi

- **Kiểm tra cấu hình trước khi chạy:** hỏi TOTO "Kiểm tra giúp mình cấu hình trước khi chạy" (có sẵn trong gợi ý ở trang Bản đồ và Quản lý AGV). TOTO rà soát bằng quy tắc cố định: xe chưa gán bản đồ hoặc đang offline, bản đồ bị đứt thành nhiều cụm, đường một chiều làm xe vào mà không ra được (hoặc ra không quay lại), node chưa nối đường, trùng tên node, thiếu trạm sạc hoặc trạm sạc dành riêng cho loại xe khác, node cửa chưa có số cửa, node thang chưa chọn thang. TOTO nói rõ đã kiểm tra gì và chưa kiểm tra gì, rồi đề nghị chỉ chỗ sửa. TOTO chỉ đọc, không tự sửa.
- **Hỏi TOTO về lỗi này:** trên thẻ cảnh báo của xe (trang Thực hiện tác vụ) có nút **Hỏi TOTO**. Bấm vào, TOTO đọc trạng thái, cảnh báo, hàng đợi, lệnh gần đây và các dòng nhật ký gần nhất của xe đó rồi tóm tắt: chuyện gì đang xảy ra, nguyên nhân có khả năng nhất, cách xử lý nhanh. Địa chỉ mạng và mật khẩu được ẩn trước khi gửi đi. Bạn cũng có thể gõ "Chẩn đoán AGV01".
- **Thích / Không thích:** dưới mỗi câu trả lời có nút 👍 và 👎. Khi bấm 👎 bạn có thể nhập cách xử lý đúng. Phản hồi vào hàng chờ để quản trị viên xem; chỉ nội dung đã được duyệt mới được bổ sung vào kho kiến thức của TOTO.
- **Sau khi hủy lệnh của xe:** ngay khi bạn hủy lệnh (hủy lệnh đang chạy hoặc hủy tất cả), TOTO tự mở thẻ tóm tắt: các bước của lượt đó **đã làm xong**, **đang làm dở** (chưa tới nơi), **chưa chạy**, vị trí hiện tại của xe (xe SLAM: node gần nhất theo tọa độ thực tế; xe Line: node thẻ đang đọc) và cảnh báo nếu xe có thể đang chở hàng. Nếu xe đang online và không có cảnh báo, thẻ có danh sách "làm nốt phần còn lại" (đi tới điểm, về sạc, về khu chờ); chọn các bước rồi bấm **Gửi các bước đã chọn** thì mới gửi. Các bước này chỉ cho xe **di chuyển** tới từng điểm, không lặp lại thao tác nâng/hạ móc hay chờ xác nhận; muốn làm đủ như quy trình cũ thì tạo lại tác vụ. Lệnh gửi lẻ (không thuộc quy trình) thì TOTO chỉ biết lệnh đó dang dở. Xe offline hoặc đang có cảnh báo thì TOTO không đề xuất việc mới. Bạn cũng có thể hỏi TOTO "xe AGV02 vừa hủy, nên làm gì tiếp".
- **Thực hành với mô phỏng:** hỏi "Hướng dẫn mình thực hành với mô phỏng" để TOTO dẫn từng bài trên trang Mô phỏng Fleet (không ảnh hưởng xe thật).

