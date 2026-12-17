# Dùng trên app điện thoại

App điện thoại (TOT ACS Mobile) dùng để theo dõi và gửi lệnh cho xe khi đang đi lại trong nhà máy. App chỉ có phần việc hằng ngày của người vận hành; các việc cấu hình (tạo bản đồ, quản lý thang máy, thêm xe mới, mô phỏng, cài đặt hệ thống) chỉ làm trên web.

## Trên app điện thoại: đăng nhập

Mở app, nhập **Tài khoản** và **Mật khẩu**, bấm **ĐĂNG NHẬP**. Bật **Lưu mật khẩu** nếu không muốn nhập lại lần sau. Báo "Tài khoản hoặc mật khẩu không đúng" thì kiểm tra lại tài khoản nhân sự của bạn. Báo không kết nối được máy chủ nhân sự thì kiểm tra điện thoại có mạng không.

Đăng xuất: vào **Hồ Sơ** (thanh dưới cùng) rồi bấm **Đăng xuất**. Hồ Sơ cũng hiện họ tên, mã nhân sự, đơn vị, phòng ban, mã chi nhánh.

## Trên app điện thoại: cài đặt lần đầu (chọn nhà máy)

Lần đầu dùng, hoặc khi danh sách xe trống / báo "Chưa chọn nhà máy", vào **Cài Đặt** (ô trên Trang Chủ):
1. **Kết nối máy chủ**: kiểm tra địa chỉ máy chủ rồi bấm **Lưu & Kiểm tra**. Báo "Kết nối thành công" là được. Địa chỉ và **Key nhà máy** do quản trị viên cấp. Đang dùng mạng nội bộ nhà máy thì để trống Key nhà máy; dùng 4G/wifi bên ngoài thì phải có Key. Muốn sửa phải bấm **Sửa địa chỉ** / **Sửa Gateway Key** (có thể cần mật khẩu kỹ thuật).
2. **Nhà máy**: chọn nhà máy của bạn trong danh sách (bấm **Tải lại** nếu chưa thấy).
3. **Mapping tổ → line AGV** (nếu nhà máy dùng): chọn tổ và tổ phụ trách rồi **Lưu**. Tên tổ hoặc số line không được trùng.

## Trên app điện thoại: Trang Chủ

Trang Chủ có các ô: **Giao Hàng**, **Nhận Hàng** (sổ nhập hàng), **Quản lý AGV**, **Danh sách lệnh**, **Lịch Sử Giao Hàng**, **Cài Đặt**. Thanh dưới cùng có **Trang Chủ**, **Thống Kê**, **Hồ Sơ**. Ở góc trên có chuông **Thông báo** hiện các cảnh báo của hệ thống (xe lỗi, mất kết nối...); bấm **Xác nhận** để đã xem. Chuông báo "Không kết nối được máy chủ" nghĩa là điện thoại không liên lạc được với hệ thống nhà máy.

## Trên app điện thoại: Quản lý AGV (xem xe và gửi lệnh)

Vào ô **Quản lý AGV**: mỗi xe là một thẻ cho biết trạng thái (Sẵn sàng, Đang chạy, Tạm dừng, Bận), pin, vị trí và loại xe. **Chạm vào thẻ** để mở rộng các nút thao tác. Xe offline thì các nút bị khóa. Nút **Xem bản đồ vị trí xe** ở trên cùng mở bản đồ có vị trí các xe.

Các nút trên thẻ xe:
- **Gửi lệnh**: chọn điểm đến rồi bấm **Gửi lệnh**. Chọn theo Tổ ("Điểm giao hàng theo Tổ"), chọn nhiều Tổ (xe đi lần lượt, hiện "Đi thứ 1, 2..."), hoặc **Điểm khác** để chọn một node bất kỳ. Tích **Xe đã có hàng (lệnh dở)** khi lệnh trước bị hủy giữa đường và xe đang mang hàng: xe đi thẳng tới điểm giao rồi về trạm, không ghé điểm lấy hàng.
- **Hủy lệnh**: hủy toàn bộ lệnh của xe (cả lệnh đang chạy lẫn các lệnh chờ), sẽ hỏi xác nhận.
- **Về sạc**: app hỏi xe đang **Có hàng** hay **Không có hàng**. Có hàng thì xe về điểm tập kết thả hàng rồi mới về trạm; không có hàng thì về thẳng trạm sạc.
- **Khu chờ**: cho xe về khu/node chờ.
- **Tiếp tục lệnh**: xe tiếp tục lệnh dở từ vị trí hiện tại (xem mục dưới).
- **Thủ công**: chỉ có ở xe loại LINE, mở màn hình điều khiển thủ công.

Khi xe đang chờ người xác nhận, trên thẻ hiện sẵn một nút lớn: **Xác nhận móc hàng** (đã đưa xe hàng vào đúng vị trí móc), **Đã lấy hàng** hoặc **Đã giao hàng**. Bấm khi công việc đó đã xong thật; xe sẽ đi tiếp.

## Trên app điện thoại: Tiếp tục lệnh khi xe đứng giữa đường

Chỉ bấm **Tiếp tục lệnh** khi đường phía trước đã trống và xe KHÔNG phải đang chờ nhường đường, chờ cửa hay chờ thang máy. Hệ thống lập lại lộ trình từ vị trí hiện tại của xe. Nếu xe chỉ đang chờ nhường đường/thang thì cứ để xe tự chạy tiếp, đừng bấm.

## Trên app điện thoại: Danh sách lệnh

Ô **Danh sách lệnh** liệt kê các lệnh của các xe. Lọc theo **Tất cả / Chờ / Đang chạy / Hoàn thành / Thất bại**. Mỗi lệnh cho biết xe, trạng thái, thời điểm tạo, người hủy (nếu bị hủy). Một số cảnh báo trên thẻ: "Xe mất kết nối", "Đang chờ xác nhận lấy/giao hàng", "Xe đứng yên ...", "Hàng chờ #N" (vị trí trong hàng chờ).
- **Hủy lệnh đang chạy**: xe sẽ dừng, lệnh đang chạy và TOÀN BỘ lệnh đang chờ của xe bị hủy.
- **Hủy lệnh đang chờ**: chỉ hủy riêng lệnh chờ đó.
- **Chạy tiếp**: như Tiếp tục lệnh ở trên, chỉ bấm khi đường trống.
- Nếu báo "Đã xóa lệnh nhưng CHƯA gửi được lệnh dừng xuống xe — kiểm tra xe" thì cần ra kiểm tra xe tại chỗ, xe có thể vẫn đang chạy.

## Trên app điện thoại: Điều khiển thủ công

Từ thẻ xe LINE chọn **Thủ công**. Bật **BẬT điều khiển thủ công**, giữ nút để lặp lệnh: **Tiến, Lùi, Rẽ trái, Rẽ phải, Dừng**; chỉnh **Tốc độ**. Xe phải dừng, không đang chạy lệnh tự động. Xong việc bấm **TẮT điều khiển thủ công**.
- **Lidar khi lái thủ công**: Tự động (theo cấu hình node), BẬT, hoặc TẮT. Khi hệ thống gửi lệnh chạy, Lidar tự bật lại.
- **Gán lại vị trí xe**: dùng khi xe bị đẩy sang chỗ khác hoặc hệ thống hiểu sai vị trí; chọn node xe đang đứng rồi **Gán**. Chỉ dùng khi xe thật sự đang ở node đó, gán sai thì xe chạy theo vị trí sai.
- **Âm thanh / Đèn / Móc hàng** (nâng, hạ móc): điều khiển trực tiếp trên xe.
- Phần **Nâng cao (Lidar, chạy thử)** cần mật khẩu kỹ thuật, dành cho kỹ thuật viên.
- Tùy chọn mở rộng khi gửi lệnh (hướng đi đầu tiên, vị trí xe hiện tại) chỉ dùng sau khi hủy lệnh hoặc đẩy xe sang chỗ khác và xe đã dừng.

## Trên app điện thoại: Thống Kê

Chọn **Thống Kê** ở thanh dưới: xem thời gian hoạt động và số chuyến của từng xe theo **Ngày / Tuần / Tháng / Tùy chọn** (chọn ngày bắt đầu, kết thúc rồi **Lấy dữ liệu**). Bấm nút làm mới để cập nhật. Thống kê chi tiết hơn (biểu đồ theo ngày, tỷ lệ thành công...) xem trên web, trang **Thống kê**.

## Trên app điện thoại: Giao Hàng và Lịch Sử Giao Hàng

**Giao Hàng**: danh sách đơn hàng cần cấp (tìm theo mã hàng, mẫu, kích cỡ, tổ; lọc theo tổ). Chạm vào một đơn để xem chi tiết, nhập **Số lượng cấp**, chọn **Kiểu cấp hàng**, **Chọn AGV** rồi **Lưu Dữ Liệu**. Số lượng cấp phải từ 1 đến số còn lại của đơn.
**Lịch Sử Giao Hàng**: xem các đơn đã cấp trong ngày hoặc trong một khoảng thời gian (**Lọc dữ liệu**), chạm vào đơn để xem chi tiết, **Xuất Excel** để lưu file.
## Trên app điện thoại: Nhận Hàng (sổ nhập hàng) và nhập hàng bằng TOTO

Ô **Nhận Hàng** là sổ các lần nhập hàng. Mỗi **mã hàng** là một bảng, gồm các cột **Cỡ**, **Màu**, **SL** (số lượng), **Thời gian**, **Người nhập**; cuối bảng có dòng **Tổng đã nhập**. Ô tìm kiếm để tìm theo mã hàng, nút lịch để lọc theo ngày; kéo xuống để tải lại. Chạm vào một dòng để **Sửa** (mã hàng, cỡ, màu, số lượng) hoặc **Xóa** dòng nhập nhầm. Muốn sửa cả bảng cùng lúc thì bấm biểu tượng **bút chì** ở thanh tiêu đề của bảng: đổi **Mã hàng** (đổi sang mã đã có thì các dòng gộp vào bảng đó), sửa cỡ, màu, số lượng, thời gian nhập từng dòng, xóa dòng, **Thêm dòng**, rồi bấm **Lưu** một lần. Muốn bỏ cả một bảng (nhập nhầm cả mã hàng) thì bấm biểu tượng **thùng rác** ở thanh tiêu đề của bảng đó, xác nhận **Xóa cả bảng**; xóa rồi không khôi phục được.

Cách nhập hàng:
1. Mở TOTO (biểu tượng nổi ở góc màn hình), bấm gợi ý **Nhập hàng**, hoặc ở màn **Nhận Hàng** bấm nút **Nhập hàng**. TOTO hiện một form có sẵn các ô **Mã hàng**, **Cỡ**, **Màu**, **Số lượng**, **Thời gian** (mặc định là "Bây giờ", chạm để chọn ngày giờ khác).
2. Điền thông tin: mã hàng và số lượng là bắt buộc; cỡ, màu có thể bỏ trống. Bấm **Thêm dòng** để nhập nhiều cỡ, màu hoặc mã hàng trong một lần (dòng mới tự lấy sẵn mã hàng của dòng trước). Bấm **Tổng hợp bảng**.
3. Cũng có thể nhắn tự do thay vì dùng form, ví dụ: "nhập hàng mã AB12 cỡ L màu đen 200 cái, lúc 14h"; khi thiếu thông tin TOTO sẽ hỏi lại. TOTO tổng hợp thành bảng theo từng mã hàng, có dòng tổng. Kiểm tra rồi bấm **Xác nhận ghi sổ**; chưa bấm thì chưa ghi gì. Mã hàng viết hoa thường khác nhau vẫn gom vào cùng một bảng.
4. Mở ô **Nhận Hàng** để xem kết quả. Tên người nhập lấy từ tài khoản đang đăng nhập.

Sổ nhập hàng chỉ xem được trên app điện thoại, và chỉ nhập được qua TOTO trên app.

**Dữ liệu sổ nhập hàng được lưu bao lâu?** Lưu **lâu dài, không có thời hạn và không tự xóa**: dù để bao nhiêu tháng, bảng và các dòng đã ghi vẫn còn nguyên cho đến khi chính người dùng xóa (xóa một dòng, hoặc bấm biểu tượng thùng rác để xóa cả bảng của một mã hàng). Tắt máy, khởi động lại hay cập nhật hệ thống không làm mất sổ. Chỉ khi bấm **Xác nhận ghi sổ** thì dữ liệu mới được ghi vào sổ; thông tin mới nhắn hoặc điền form mà chưa xác nhận thì chưa được lưu (thẻ xác nhận hết hạn sau 5 phút). Ngoài ra hệ thống còn **sao lưu dữ liệu nhà máy mỗi ngày** sang nơi lưu riêng và giữ các bản sao trong khoảng 2 tháng gần nhất, nên nếu máy nhà máy hỏng vẫn khôi phục lại được sổ (việc khôi phục do người quản trị hệ thống thực hiện, có thể mất phần ghi sau lần sao lưu gần nhất). Muốn giữ bản cho mục đích riêng thì nên ghi chép thêm ngoài hệ thống.

## Trên app điện thoại: Trợ lý ảo

Trợ lý ảo tên **TOTO**: biểu tượng khuôn mặt robot nhỏ nổi ở góc màn hình (hiện trên mọi màn hình sau khi đăng nhập; giữ và kéo để dời chỗ nếu che nút): chạm vào để hỏi cách dùng hệ thống, hỏi tình trạng xe hiện tại ("xe nào đang chạy", "xe nào pin thấp"). Trợ lý có thể đề xuất việc như gửi xe tới Tổ, về sạc, dừng, hủy lệnh nhưng luôn hiện thẻ **Xác nhận**; xe chỉ chạy khi bạn bấm **Xác nhận**, bấm **Bỏ qua** thì không gửi gì.

Khi có xe **báo lỗi về server** (dừng khẩn, lỗi firmware, vi phạm vùng an toàn, kẹt không rõ lý do, lỗi móc) hoặc xe đang online bỗng **mất kết nối**, TOTO hiện **bong bóng đỏ "TOTO · XE BÁO LỖI"** phía trên biểu tượng, kèm rung nhẹ. Bấm vào bong bóng để TOTO mở sẵn câu hỏi "xe đang báo lỗi gì và nên làm gì"; bấm **×** để đóng; tự ẩn sau khoảng 45 giây. Mỗi lần lỗi chỉ báo một lần; chỉ báo khi app đang mở. Web nhà máy cũng có thông báo này.

## Việc nào làm trên app, việc nào làm trên web

Làm được trên app: xem trạng thái và vị trí xe, gửi lệnh, hủy lệnh, về sạc, khu chờ, tiếp tục lệnh, xác nhận lấy/giao hàng, điều khiển thủ công, xem danh sách lệnh, thống kê cơ bản, nhận thông báo, hỏi trợ lý.
Chỉ làm được trên web: tạo/sửa bản đồ và node, quản lý thang máy, thêm/sửa/xóa xe, mô phỏng, nhật ký, thống kê chi tiết, cài đặt hệ thống và tích hợp.
