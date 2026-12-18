# Xe kéo (tow) và rơ-moóc (trailer)

## Cài chế độ vận hành

Vào **Quản lý AGV → thẻ Cấu hình → Chế độ vận hành (xe kéo)**. Chỉ áp dụng cho xe loại tow/trailer, xe carry không bị ảnh hưởng. Ba chế độ:

1. **Tự động lấy & cấp hàng (thả rỗng → lấy đầy → thả đầy):** xe tự làm trọn chu trình: lấy xe hàng rỗng, thả ở tổ, lấy xe hàng đầy, đưa tới điểm thả cố định (Staging), rồi về sạc.
2. **Chở hàng — có móc xe hàng:** xe lấy xe hàng (nâng móc ở điểm lấy), đi tới đích, chờ người xác nhận. Móc chỉ thao tác ở điểm lấy; điểm giao chỉ chờ xác nhận.
3. **Chở hàng — thùng gắn cố định, không móc:** xe chở thùng cố định tới đích, mọi điểm dừng đều chờ xác nhận.

**Sau khi người dùng xác nhận** (chế độ có móc), chọn xe:
- **Về thẳng trạm sạc** (mang theo xe hàng), hoặc
- **Kéo xe hàng tới điểm thả cố định (Staging), thả rồi về trạm sạc.**

## Móc hàng

Trong **Quản lý AGV → Điều khiển → Móc hàng** có nút **NÂNG móc** và **HẠ móc**. Khi tự động, xe tự nâng móc trước một node khi sắp tới điểm lấy hàng, rồi chờ xác nhận ở điểm lấy.

## Lưu ý riêng của rơ-moóc

- Chỉ đi **một chiều tiến**, không lùi, không quay đầu. Muốn rời trạm có lùi thì cấu hình *Lùi mù + quay đầu khi rời trạm* ở node trạm.
- Trong thang máy rơ-moóc chỉ đi được cặp cửa **đối diện nhau** (đi thẳng xuyên cabin).
- Có thể bị cấm vào một số node/đường theo loại xe (xem tài liệu cấu hình node).
- Hướng đi riêng cho rơ-moóc đặt ở từng đường; chỉ có tác dụng với các loại xe được phép đi qua đó.

## Điểm cần cấu hình trên bản đồ

- Node **thả hàng rỗng** và node **lấy hàng đầy** cho mỗi Tổ (cùng số Tổ, khác vai trò).
- Đúng một node **Staging (thả hàng đầy cố định)** và (nếu cần) đúng một node **lấy hàng rỗng cố định gần trạm**.
- Trạm sạc dành riêng cho loại xe nếu muốn tách.
