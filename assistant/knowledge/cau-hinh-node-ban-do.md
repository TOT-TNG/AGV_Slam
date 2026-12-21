# Cấu hình node và bản đồ (Bản đồ → Tạo bản đồ)

Dành cho người thiết lập bản đồ. Mọi thay đổi chỉ có hiệu lực sau khi bấm **Lưu**. Sau khi lưu, hệ thống tự nạp lại bản đồ (có thể mất vài giây). Nên lưu trước khi rời trang. Khi xe đang chạy lệnh, tránh sửa bản đồ.

## Thao tác chung

- Đặt **node**, nối bằng **đường**; chọn nhiều phần tử bằng Shift + bấm hoặc kéo chọn vùng. Có thể **sao chép (Ctrl+C) / dán (Ctrl+V)** node, và **áp dụng cấu hình cho tất cả node đã chọn** (ô để "giữ nguyên" thì không bị đổi).
- **Khu vực** (phím K): hình khối có chữ chỉ để hiển thị vùng, luôn nằm dưới đường và node.
- Mỗi node có **ID node (số thẻ RFID)** có thể sửa, và **tên/nhãn** hiển thị.
- **Tương thích AGV** của node: *RFID Tag* (xe chạy theo thẻ vật lý), *SLAM-QR* (xe tự định vị) hoặc *BOTH* (cả hai).
- **Nhiều tầng:** thêm tầng ở danh sách tầng, mỗi tầng có tên, ghi chú, **số tầng** (phải khác nhau giữa các tầng), ảnh nền riêng. Có thể nhập một bản đồ khác hoặc bản vẽ vào một tầng.

## Loại vị trí của node

- **Normal:** node thông thường.
- **Conveyor:** băng tải / điểm nhận hàng.
- **Charger:** trạm sạc.
- **Dropoff:** điểm thả hàng (thường gắn với một Tổ).
- **Home:** điểm gốc / về nhà.
- **Buffer:** khu chờ/đệm. **Parking:** đỗ xe. **Wait:** điểm chờ.
- **Door:** cửa tự động (xem tài liệu cửa).
- **Elevator:** thang máy (xem tài liệu thang máy).

## Hành động khi đến nơi (Arrival action)

- *Mặc định:* theo loại tác vụ.
- **WAIT_SYS** — xe dừng tại node và chờ hệ thống (thường dùng cho điểm lấy hàng, điểm trung chuyển).
- **WAIT_USER** — xe dừng chờ người bấm xác nhận (thường dùng cho điểm giao hàng).
- **WAIT_CHARGE** — xe vào chế độ sạc.

**Tổ được cấp hàng:** một node lấy hàng có thể ghi nhiều tên tổ mà nó phục vụ (nhập tên tổ rồi Enter).

## Hướng tiếp cận (approach)

- *Tiến thẳng* (mặc định; trạm sạc tự lùi vào).
- *Tiến vào* (ép tiến, kể cả trạm sạc).
- *Lùi vào* (điểm cụt/điểm chờ/trạm sạc cần lùi vào).
- Khi rời node, xe tự đi theo hướng ngược với lúc vào nếu đường kế tiếp quay lại node cũ.

## Trạm sạc và điểm chờ

- **Trạm sạc dành riêng cho loại xe:** Dùng chung, hoặc chỉ Carry / chỉ Tow / chỉ Trailer.
- **Mức ưu tiên** (1 = ưu tiên cao nhất): khi lệnh Về trạm/Về chờ có nhiều node để chọn, xe vào node ưu tiên cao nhất còn trống; đầy mới sang node kế. Để trống = ưu tiên thấp nhất.
- **Cho điểm chờ sạc được:** đặt node loại **Wait**, chọn *Hành động khi đến nơi* = **WAIT_CHARGE**; nếu xe phải lùi vào thì chọn *Lùi vào*; chọn mức ưu tiên và loại xe cho phép nếu cần. Lệnh "Về chờ" khi tới node này sẽ sạc luôn. Lệnh "Về trạm" (sạc) vẫn chỉ chọn các node loại Charger. Khi tất cả trạm sạc đều bận, xe được đưa về điểm chờ.
- Sau khi lưu, nếu xe tới điểm chờ mà không sạc, mở **Nhật ký → Logs** và kiểm tra dòng của node đó: phải thấy hành động WAIT_CHARGE. Nếu thấy WAIT_SYS thì cấu hình chưa được lưu hoặc đang sửa nhầm bản đồ/node.
- **Lùi mù + quay đầu khi rời trạm (Trailer):** nhập thời gian lùi (giây) và hướng quay để rơ-moóc rời trạm đúng.

## Rẽ và quay

- **Hướng rẽ tại tag RFID** (chiều tiến / chiều lùi): đi thẳng, rẽ phải, rẽ trái.
- **Junction Turn Map:** khai báo "đến từ node nào → node này → đi tiếp node nào, chiều tiến/lùi thì rẽ gì" cho ngã ba/ngã tư.
- **Cho phép quay** tại node hay không.
- **Lidar vật cản** tại node: Bật (bình thường) hoặc Tắt (vô hiệu hóa khi qua node này, dùng cho chỗ hẹp, cửa, thang).

## Tổ và xe kéo

- **Tổ:** nhập số tổ cho node giao hàng; người dùng chọn Tổ thay vì node.
- **Vai trò cho xe Trailer/Tow:** *Thả hàng rỗng (đường đi)* hoặc *Lấy hàng đầy (đường về)* — hai node cùng số Tổ, khác vai trò. Một node dùng chung cho nhiều Tổ thì khai danh sách Tổ dùng chung.
- **Điểm thả hàng đầy cố định (Staging)** và **điểm lấy hàng rỗng cố định gần trạm**: đánh dấu đúng một node mỗi loại trên bản đồ.
- **Hành động mặc định** của node: Không có / PICKUP (nhặt hàng) / DROP (thả hàng), có thể khác nhau theo loại xe.

## Vùng cấm theo loại xe

Ở mục **Loại xe được phép vào node này**: không tick loại nào = mọi loại xe được vào. Tick một vài loại = chỉ các loại đó được vào, đi qua, đỗ hay dừng chờ; loại khác bị cấm tuyệt đối. Đường cũng có thể đặt **hướng riêng cho từng loại xe** (ví dụ rơ-moóc chỉ đi một chiều); hướng riêng chỉ có tác dụng trong phạm vi các loại xe đó được phép.

## Node chờ giải bí

Có thể đánh dấu một nhánh phụ ít dùng làm **node chờ**: khi cả hệ thống đứng im vì các xe khóa chéo nhau, một xe sẽ tạm vào đây nhường đường.

## Bản đồ SLAM (có ảnh nền) — khóa vị trí

- Bản đồ SLAM chạy theo **tọa độ thật**: dời một node hoặc kéo một cạnh cong dù rất ít cũng làm xe đi sai. Vì vậy khi bản đồ đang mở có ảnh nền, **vị trí node và cạnh bị khóa**: bấm vào node chỉ để chọn và chỉnh cấu hình, kéo thì không di chuyển; ô X/Y chỉ để xem; căn hàng cũng bị chặn.
- Muốn di chuyển: bấm nút **🔒 Khóa vị trí** trên thanh trên và nhập **mật khẩu đăng nhập hệ thống**. Được mở khóa 10 phút; nút chuyển sang "Đã mở khóa" (bấm lại để khóa ngay). Tải bản đồ khác hoặc **Lưu** xong thì tự khóa lại.
- Thêm node/cạnh mới, xóa, và chỉnh mọi cấu hình (tốc độ, LIDAR, loại node…) **không bị khóa**.
- Khóa này chống thao tác nhầm, không thay cho phân quyền.
- Thanh trên có nút **🗺 Ảnh nền** (chỉ hiện khi có ảnh nền): hiện/ẩn ảnh nền, chỉnh độ mờ và **cỡ node**. Node trên bản đồ SLAM mặc định nhỏ hơn để không che các cạnh nằm gần nhau; kéo thanh "Cỡ node" nếu muốn to/nhỏ hơn.
- Nạp bản đồ SLAM: mỗi đoạn hai chiều từng được lưu thành hai cạnh ngược chiều; trình soạn gộp lại thành một cạnh hai chiều cho khỏi bị vẽ chồng (thông báo ghi số cặp đã gộp; lưu lại để áp dụng).
- Với node SLAM, tốc độ chỉ cài ở **từng cạnh** (xe đến node là coi như vào cạnh mới, chạy theo tốc độ cạnh đó); node SLAM không có ô tốc độ riêng. Node Line giữ nguyên như cũ. Ô thuộc tính của node có mục **Cạnh nối với node này** để chỉnh LIDAR từng cạnh ngay tại node.

## Lỗi hay gặp khi vẽ bản đồ

- Xe không đi vào khu vực: kiểm tra loại xe được phép của node.
- Khu vực không hiện trên bản đồ theo dõi/điện thoại: chưa Lưu bản đồ.
- Hai tầng trùng **số tầng**: trình chỉnh sửa sẽ từ chối; đổi số tầng cho khác nhau.
- Node ở tầng khác cần **cùng số thẻ** nếu là cabin thang dùng chung (xem tài liệu thang máy).
