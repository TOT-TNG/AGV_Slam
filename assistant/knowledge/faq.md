# Câu hỏi thường gặp (trang Trợ giúp)

Nguồn: trang **Trợ giúp** của giao diện web.

## Bắt đầu — Giao diện, ngôn ngữ, tìm kiếm

### Đổi ngôn ngữ hoặc giao diện sáng/tối ở đâu?

Dùng nút **ngôn ngữ** (VI / EN) và công tắc **sáng / tối** ở góc trên bên phải của mọi trang. Lựa chọn được nhớ cho lần mở sau.

### Tìm nhanh một tác vụ, AGV hay node thế nào?

Bấm vào ô tìm kiếm hoặc nhấn **Ctrl** + **K**. Gõ vài chữ, hệ thống gợi ý những mục có thật trong trang (tên tác vụ, AGV, node…). Chọn một gợi ý để lọc ngay.

## Bản đồ — Vẽ node, đường, vùng

### Tạo bản đồ và thêm node, đường đi như thế nào?


- Vào **Bản đồ → Tạo bản đồ**.
- Chọn công cụ node để đặt điểm, công cụ đường để nối hai node.
- Chọn một node để cấu hình: loại (trạm sạc, chờ, giao hàng…), tổ, hành động khi tới nơi.
- Lưu bản đồ trước khi rời trang.

### Làm sao cấm một loại xe đi vào một khu vực?

Trong cấu hình node, chọn **loại AGV được phép**. Xe không thuộc loại đó sẽ bị cấm cứng khỏi node này khi hệ thống tìm đường.

## Tác vụ — Tạo, giao và theo dõi lệnh

### Tạo một quy trình (workflow) tác vụ như thế nào?


- Vào **Quản lý tác vụ → Tạo tác vụ**.
- Bấm các hành động ở thư viện bên trái (Đi đến điểm, Sạc pin, Về khu chờ, Chờ tại chỗ) hoặc dùng một bộ mẫu nhanh.
- Bấm từng bước để chỉnh tốc độ, thời gian chờ, ghi chú và mức ưu tiên.
- Đặt tên rồi bấm **Lưu quy trình**. Quy trình xuất hiện ở **Danh sách tác vụ**.

### Quy trình đã lưu có chứa điểm đến không?

Không. Quy trình chỉ lưu các bước và thông số; điểm đến được chọn khi bạn giao lệnh thật cho một AGV. Nhờ vậy cùng một quy trình dùng lại cho nhiều xe và nhiều bản đồ.

### Giao lệnh trực tiếp cho một xe thế nào?

Mở **Bản đồ theo dõi**, bấm vào **icon xe** trên bản đồ để xem đường đi và trạng thái chi tiết (pin, vị trí, lệnh đang chạy), rồi gửi xe tới một điểm hoặc một tổ.

## AGV — Xe, hàng đợi, lỗi

### Xe đang offline thì lệnh đã giao có mất không?

Không. Lệnh được giữ trong hàng đợi (lưu cả khi khởi động lại hệ thống). Khi xe online trở lại, nó tiếp tục làm nốt các lệnh còn lại.

### Trên bản đồ xe hiện cảnh báo đỏ, tôi làm gì?

Đó là lỗi hệ thống tự phát hiện (ví dụ mã lỗi từ xe, kẹt đường, va chạm). Bấm vào xe để đọc nội dung cảnh báo, xử lý ngoài hiện trường rồi đưa xe về trạng thái bình thường. Chi tiết nằm ở **Nhật ký → Logs**.

### Làm sao thêm hoặc sửa thông tin một AGV?

Vào **Quản lý AGV**. Tại đây bạn thêm xe mới, đổi tên, chọn loại xe và chế độ vận hành, hoặc xóa xe không còn dùng (có hộp xác nhận trước khi xóa).

## Thang máy & Cửa — Đi nhiều tầng, cổng

### Xe đi sang tầng khác bằng thang máy như thế nào?

Hệ thống tự điều phối: xe tới cửa thang, gọi thang, vào khi thang sẵn sàng rồi ra ở tầng đích. Trạng thái từng thang và cửa theo dõi tại **Thang máy & Cửa**.

### Thang máy báo lỗi, xe bị kẹt giữa đường?

Mở **Thang máy & Cửa** để xem thang đang ở trạng thái nào và thông điệp gần nhất. Xử lý thang trước; sau khi thang hoạt động lại, xe sẽ tiếp tục hành trình mà không cần giao lại lệnh.

### Làm sao thử thang máy và cửa tự động mà không cần cho xe chạy thật?

Vào **Thang máy & Cửa**, chọn thang (hoặc cửa) trong danh mục bên trái. Có các cách thử, từ đơn giản đến đầy đủ:

- **Thử cửa tự động:** ở khung **Cửa tự động**, bấm **MỞ cửa** hoặc **ĐÓNG cửa**. Không cần xe đang chờ; dùng khi bảo trì hoặc kiểm tra cửa.
- **Đưa thang tới một tầng:** bấm chọn tầng rồi bấm **Chọn tầng trước / Đưa tới tầng**. Thang tự đóng cửa, chạy tới tầng đó, mở cửa và giữ mở chờ xe. Nút **Chỉ gọi tầng** chỉ gọi thang, không giữ cửa.
- **Giữ cửa thang:** bấm **Giữ cửa mở** (chọn thời gian tối đa từ 1 đến 60 phút, hết giờ tự đóng). Bấm **Thả & đóng cửa** hoặc **Đóng nhanh cửa ngay** để đóng.
- **Giả lập người bấm nút gọi ngoài sảnh:** ở khung bộ gọi, chọn tầng và bấm nút gọi; nút tự nhả sau thời gian bạn chọn.
- **Chạy thử trọn một chuyến xe đi thang (mục Nâng cao):** chọn tầng xe gọi thang, tầng xe đi tới, số giây xe vào/ra cabin, rồi bấm **Chạy thử 1 chuyến**. Hệ thống giả lập đúng quy trình: gọi thang, mở cửa, xe vào, đóng cửa, chạy tới tầng đến, mở cửa, xe ra, đóng cửa. Có ba cách biết thang "đã tới":
  - **Cảm biến tầng** (như xe thật): kiểm tra được cả cảm biến. Nếu cảm biến chưa nối, bài test dừng sau khoảng 12 giây và báo lỗi.
  - **Tự nhìn thang rồi bấm "Thang đã tới":** hệ thống gửi đủ lệnh và dừng chờ bạn ở mỗi chặng. Kiểm tra được lệnh và cửa, không kiểm tra được cảm biến.
  - **Tự tính theo thời gian:** chỉ để chạy thử chuỗi lệnh, hoàn toàn không kiểm tra thang có thật sự tới hay không.
  Kết quả hiện từng bước; bước đỏ là bước lỗi. Bấm **Hủy** để dừng bài test.
- **Khôi phục khi thang lạ:** bấm **Reset master** (hoặc **Reset bộ gọi này**) để đưa bộ điều khiển về trạng thái ban đầu.

Lưu ý an toàn: trước khi thử, bảo đảm không có xe đang chạy lệnh đi thang, và không có người hoặc hàng trong cabin. Thử xong nhớ **thả cửa** nếu đã giữ cửa mở.

## Nhật ký & Thống kê — Lịch sử, biểu đồ, báo cáo

### Xem lại lịch sử các lệnh đã chạy ở đâu?

**Nhật ký → Lịch sử hoạt động** liệt kê từng lệnh với xe thực hiện, điểm đến, thời gian giao/hoàn thành, trạng thái và người gửi lệnh. Dùng các nút trạng thái và ô tìm kiếm để lọc.

### Đọc biểu đồ trong trang Thống kê thế nào?

Chọn khoảng thời gian (Tuần, Tháng, Quý, Năm hoặc tùy chỉnh) và, nếu cần, một AGV. Biểu đồ cột cho số nhiệm vụ hoàn thành, đường cho thất bại/hủy; vòng tròn cho tỉ lệ trạng thái. Rê chuột vào khối để xem chi tiết.

### Thử nghiệm mà không ảnh hưởng hệ thống thật?

Dùng **Quản lý tác vụ → Mô phỏng Fleet**. Mô phỏng chạy tách riêng khỏi hệ thống thật nên không ghi vào dữ liệu thật. Cần chuẩn bị môi trường mô phỏng riêng; hỏi quản trị viên nếu chưa có.

## Ghi và xem hàng nhập (sổ nhập hàng)

*Về thời gian lưu:* dữ liệu sổ nhập hàng lưu lâu dài, không tự xóa theo thời gian; chỉ mất khi người dùng tự xóa dòng hoặc xóa bảng. Chỉ khi bấm Xác nhận ghi sổ thì mới được lưu (thẻ hết hạn sau 5 phút). Hệ thống sao lưu hằng ngày và giữ các bản sao khoảng 2 tháng gần nhất để khôi phục khi máy nhà máy hỏng.

Sổ nhập hàng **chỉ có trên app điện thoại**, không có trên web. Trên app, nhắn cho TOTO "nhập hàng" (hoặc bấm gợi ý **Nhập hàng**) để điền form mã hàng, cỡ, màu, số lượng, thời gian nhập; xem, sửa, xóa các bảng theo mã hàng ở ô **Nhận Hàng** trên trang chủ của app. Mỗi mã hàng một bảng, cuối bảng có dòng **Tổng đã nhập**. Chi tiết xem mục "Nhận Hàng (sổ nhập hàng)" trong phần hướng dẫn app điện thoại.
