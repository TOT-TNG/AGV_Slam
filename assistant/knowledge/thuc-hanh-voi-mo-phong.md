# Thực hành an toàn với Mô phỏng Fleet (dành cho người mới)

Trang **Mô phỏng Fleet** (trong menu Task Manager) cho phép tập tạo bản đồ, giao lệnh và xem cách điều phối tránh kẹt mà **không ảnh hưởng xe thật đang chạy dưới xưởng** và không ghi vào dữ liệu thật. Đây là nơi nên tập trước khi làm trên hệ thống thật. Khi người dùng nói "hướng dẫn mình thực hành", TOTO dẫn từng bài dưới đây, mỗi lần một bước, và có thể chỉ đúng ô trên trang mô phỏng.

## Chuẩn bị

1. Mở **Mô phỏng Fleet**.
2. Nếu muốn tập chỉnh bản đồ mà không đụng bản đồ thật: ở trang **Bản đồ → Tạo bản đồ**, tải bản đồ thật rồi bấm nút **Sao chép** trên thanh công cụ để tạo một bản đồ mới y hệt dùng riêng cho việc tập. Mô phỏng đọc node/đường từ bản đồ bạn chọn, nên chọn bản sao này.
3. Chỉ cần nhớ: mọi thứ trong mô phỏng là xe ảo. Muốn dừng lúc nào cũng bấm **Dừng**.

## Bài 1 — Chạy thử tự nhiên (5 phút)

1. Chọn **Bản đồ** (bản sao tập), **Loại xe mô phỏng** (ví dụ chở), **Số xe ảo** khoảng 4, **Chế độ 1 · Chạy tự nhiên**, thời gian chạy 0,1 giờ.
2. Bấm **Bắt đầu**. Xe ảo tự nhận tác vụ liên tục.
3. Xem bản đồ: xe chạy, nhường nhau ở ngã tư. Khi kết thúc đọc bảng kết quả: số lần va chạm, số lần kẹt hơn 5 phút, số lần gặp nhau ở ngã tư.
4. Hiểu kết quả: va chạm hoặc kẹt nhiều thường do đường một chiều ngược nhau, đường quá hẹp hoặc thiếu chỗ tránh. Sửa bản đồ rồi chạy lại để so sánh.

## Bài 2 — Tự giao lệnh (Chế độ 2)

1. Chọn **Chế độ 2 · Giao lệnh** rồi **Bắt đầu**. Xe đứng yên.
2. Bấm vào biểu tượng một xe trên bản đồ, chọn điểm đến, gửi lệnh. Xe chạy đúng như xe thật.
3. Thử gửi hai xe đi ngược chiều nhau trên cùng một đoạn để xem hệ thống nhường đường và xử lý ra sao. Đây là cách tập "điều phối xe tránh kẹt".
4. Thử gửi lệnh về trạm sạc, rồi thử hủy lệnh để quen thao tác.

## Bài 3 — Cố ý tạo lỗi để học cách sửa

Làm trên **bản đồ sao chép**, không làm trên bản thật:
1. Đổi hai đường liền nhau thành một chiều ngược nhau, chạy mô phỏng và quan sát xe bị kẹt hoặc không có đường ra.
2. Quay lại bản đồ, sửa lại **Hướng di chuyển** của đường, chạy lại và so sánh kết quả.
3. Hỏi TOTO "Kiểm tra giúp mình cấu hình trước khi chạy": TOTO rà soát và chỉ ra đúng chỗ bị đứt mạng hoặc đường một chiều làm xe mắc kẹt. Đây là cách luyện đọc lỗi cấu hình.

## Bài 4 — Tập đọc sự cố

1. Chạy mô phỏng cho tới khi có mục trong **Sự cố gần đây** (va chạm, kẹt).
2. Với mỗi sự cố, xác định xe nào, ở node nào, và nguyên nhân có thể (ngược chiều, thiếu chỗ nhường, đường hẹp).
3. Hỏi TOTO "Chẩn đoán" kèm tên xe để xem cách TOTO đọc trạng thái và nhật ký.

## Lưu ý

- Mô phỏng chạy riêng, **song song** với hệ thống thật: cả hai cùng chạy được, và xe ảo không nhận hay gửi lệnh tới xe thật.
- Kết quả mô phỏng chỉ để thử và học; quãng đường, thời gian là xấp xỉ. Luôn thử lại với xe thật ở tốc độ thấp và có người theo dõi trước khi chạy chính thức.
- Muốn bắt đầu lại: bấm **Dừng**, rồi chỉnh cấu hình và **Bắt đầu** lần nữa.
