# Giao thông, vật cản và nhường đường

Hệ thống điều phối nhiều xe trên cùng bản đồ để không đâm nhau. Người vận hành không phải làm gì, nhưng cần hiểu xe sẽ xử lý thế nào để khỏi lo khi thấy xe đứng chờ.

## Xe đứng chờ là bình thường khi

- Node phía trước đang có xe khác hoặc đã được xe khác giữ chỗ.
- Hai xe đi ngược chiều gặp nhau trên đường hẹp (**đối đầu**): hệ thống chọn xe đi trước, xe kia dừng chờ (hoặc nhích tới chỗ thoáng) rồi đi tiếp. Nếu quãng chung ngắn và xe kia đang chạy, xe sẽ chờ thay vì đi vòng xa.
- Xe đang chờ thang, cửa tự động hoặc chờ người bấm xác nhận.
- Xe tạm nhích sang node thoáng để nhường rồi quay lại, chỉ khi thật sự cần.

Khi nhiều xe khóa chéo nhau, hệ thống tự phát hiện bế tắc và chọn một xe lùi hoặc vào **node chờ giải bí** (nếu bản đồ có cấu hình) để mở đường. Bế tắc hiếm khi kéo dài; nếu xe đứng im quá lâu, xem cảnh báo đỏ và Logs.

## Khi gặp vật cản

1. Cảm biến của xe báo **OBSTACLE/vật cản**: xe **dừng ngay**. Hệ thống ghi nhận và đợi vật cản đi.
2. Sau khoảng vài giây nếu vật cản vẫn còn, hệ thống thử **đi đường khác** (cùng chiều, rồi chiều ngược lại nếu xe lùi được; xe được cài là không lùi được, như rơ-moóc, thì không đổi sang lùi).
3. Nếu không có đường khác, xe **đứng yên chờ** cho đến khi vật cản tự hết rồi **đi tiếp theo kế hoạch cũ**.
Xe không được tự chạy mù để tránh vật cản. Gặp vật cản lúc đang bấm "Về trạm", xe cũng dừng chờ rồi mới đi tiếp, không tự dò vị trí bằng cách chạy mù.

Việc cần làm: kiểm tra thực tế có người/hàng/xe đẩy chắn đường không, dọn rồi xe tự đi tiếp. Nếu vật cản báo mà thấy đường trống, nhờ kỹ thuật kiểm tra cảm biến (lidar) của xe.

## Điều khiển thủ công không có bảo vệ

Lái tay (nút mũi tên, Chạy thử đến node) **không qua hệ thống giao thông và chống vật cản**; xe chạy theo tốc độ đã chọn (mặc định cao hơn tốc độ tự động) và không biết thang máy. Chỉ dùng khi bảo trì, có người đứng quan sát và tốc độ thấp.

## Hướng đi và quay đầu

- Xe tự chọn tiến hoặc lùi theo đường đi và theo cấu hình node. Điểm cụt/điểm chờ: vào bằng hướng nào thì ra bằng hướng ngược lại.
- Xe rơ-moóc chỉ đi tiến.
- Muốn cấm khu vực đối với một loại xe, dùng **Loại xe được phép vào node** trên bản đồ.

## Cảnh báo đỏ do hệ thống phát hiện

Hệ thống tự đặt cảnh báo đỏ cho xe khi: xe đứng im không rõ lý do hơn một phút, nghi xe không thực hiện kế hoạch (gửi lại nhiều lần mà xe không đi), xe đi lệch tuyến lặp lại, móc không nâng/hạ được sau nhiều lần thử, hoặc nguy cơ va chạm vật lý với xe khác. Cảnh báo tự biến mất khi xe chạy lại bình thường.
