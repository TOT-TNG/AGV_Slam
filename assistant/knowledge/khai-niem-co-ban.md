# Khái niệm cơ bản của hệ thống TOT ACS

TOT ACS là hệ thống điều phối xe tự hành (AGV) trong nhà máy. Người vận hành giao lệnh trên **web** hoặc **app điện thoại**, hệ thống tự tìm đường, nhường đường giữa các xe, gọi thang máy, mở cửa tự động và theo dõi trạng thái từng xe. Trợ lý ảo **TOTO** trả lời câu hỏi và đề xuất lệnh.

## Các từ thường gặp

- **Node (điểm, thẻ, tag):** một điểm trên bản đồ. Với xe chạy theo thẻ từ (RFID), mỗi node ứng với một **thẻ RFID** dán dưới sàn; số thẻ chính là số node. Xe biết mình đang ở đâu nhờ quẹt thẻ.
- **Đường (cạnh):** đoạn nối hai node, có thể một chiều hoặc hai chiều, thẳng hoặc cong. Mỗi đường có tốc độ tối đa riêng (và có thể khác nhau cho chiều tiến/lùi).
- **Bản đồ:** tập node, đường, tầng và khu vực. Một bản đồ có thể có **nhiều tầng**; mỗi tầng là một thẻ (tab) trong trình chỉnh sửa. Số node phải duy nhất trong cả bản đồ.
- **Tổ:** nhóm/chuyền sản xuất cần cấp hàng. Người dùng chọn "Tổ 3" thay vì nhớ số node; hệ thống tự đưa xe tới node của tổ đó.
- **Quy trình (workflow):** chuỗi bước đã lưu như Đi đến điểm, Sạc pin, Về khu chờ, Chờ tại chỗ. Quy trình không chứa điểm đến; điểm đến chọn khi giao lệnh thật.
- **Lệnh (tác vụ):** một việc cụ thể giao cho một xe (đi tới node, giao hàng, về trạm sạc...). Mỗi xe có một **hàng đợi lệnh**; lệnh nào đến trước làm trước.
- **Trạm sạc:** node loại Charger. Xe lùi vào hoặc tiến vào (tùy cấu hình node), tới nơi thì bắt đầu sạc.
- **Điểm chờ (khu chờ, standby):** node loại Wait/Buffer/Parking, nơi xe đứng chờ khi rảnh. Điểm chờ cũng có thể cấu hình để **sạc được** (xem tài liệu cấu hình node).
- **Chờ hệ thống / chờ người:** khi tới nơi xe dừng và chờ. *Chờ hệ thống* (WAIT_SYS) là xe dừng rồi hệ thống tự cho đi tiếp; *chờ người* (WAIT_USER) là xe dừng đến khi người bấm **xác nhận** (ví dụ "Đã giao hàng xong").
- **Thang máy / cửa tự động:** thiết bị trên đường đi của xe, hệ thống tự gọi và điều khiển (xem tài liệu thang máy và cửa).

## Các loại xe

- **Carry (chở):** xe chở hàng trực tiếp, có thể tiến và lùi.
- **Tow (kéo):** đầu kéo móc xe hàng; có thể nâng/hạ móc.
- **Trailer (rơ-moóc, đầu kéo):** chỉ đi một chiều tiến, không lùi và không quay đầu được. Một số node/đường có thể cấm riêng loại này.

Chế độ vận hành của xe kéo xem tài liệu "Xe kéo và rơ-moóc".

## Trạng thái và dữ liệu

- Trạng thái xe: **Đang chạy, Rảnh, Đang chờ, Offline, Lỗi** (xem tài liệu giải thích trạng thái).
- Lệnh đang chờ trong hàng đợi **không mất** khi xe offline hoặc khi server khởi động lại; xe online lại sẽ làm tiếp.
- Mỗi nhà máy có dữ liệu riêng (bản đồ, xe, lệnh, sổ nhập hàng). App điện thoại chọn nhà máy ở lần cài đầu.

## Nên đọc tiếp

- Các trang web: *Các trang của giao diện web*.
- Cấu hình bản đồ và node: *Cấu hình node và bản đồ*.
- Giao lệnh hàng ngày: *Giao lệnh và vận hành xe*.
- Điều khiển tay: *Điều khiển thủ công và Quản lý AGV*.
- Thang máy, cửa: *Thang máy và cửa tự động*.
- Xe gặp vật cản, nhường đường: *Giao thông, vật cản và nhường đường*.
- Sự cố: *Xử lý sự cố khi vận hành*.
