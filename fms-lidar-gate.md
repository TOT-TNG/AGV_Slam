# Hướng dẫn tích hợp cho dev FMS — Quét lidar trước cửa thang máy (LIDAR_GATE 40/41) & các lệnh lidar

> **Đối tượng:** Dev phát triển FMS thật (Server điều phối).
> **Áp dụng cho:** AGV KÉO (`Arduino Mega 2560` + `ESP32-C5 bridge`), firmware từ **2026-12-09**.
> **Liên quan:** quy trình thang máy [elevator/docs/07-tich-hop-fms.md](../../elevator/docs/07-tich-hop-fms.md),
> bảng Action Code đầy đủ [protocol.md](protocol.md), cơ chế ACK lệnh [fms-command-ack.md](fms-command-ack.md).

---

## 1. Tóm tắt nhanh (TL;DR)

| Mã | Tên | Dùng khi | Hành vi |
|---|---|---|---|
| **40** | `LIDAR_GATE_FWD` | Xe **đi tiến** vào thang (thẻ sát cửa thang) | Xe **dừng hẳn** tại thẻ, quét **lidar dài phía trước (CBVC5)** |
| **41** | `LIDAR_GATE_BWD` | Xe **đi lùi** ra/vào thang (trong cabin trước khi lùi ra) | Xe **dừng hẳn** tại thẻ, quét **lidar xa phía sau (CBVC4)** |
| 36 | `LIDAR_GATE` | *(cũ — nên chuyển sang 40/41)* | Như 40/41 nhưng tự chọn cảm biến theo chiều xe đang đặt |

Quy tắc chung cho 40/41:
- Có vật trong vùng quét → xe **đứng chờ**, không có lệnh nào từ FMS ép xe đi được (trừ `stop`).
- Vùng quét **trống liên tục 1 giây** → xe **tự đi tiếp**, FMS không cần gửi gì.
- Trống ngay từ đầu → xe vẫn đứng ~1 giây rồi mới đi (cố ý, để lidar quét đủ cả khoang).

> **Lidar an toàn thông thường** (`LIDAR_OFF` 20 / `LIDAR_ON` 21 — giảm tốc/dừng khẩn khi đang chạy) và thay đổi
> quan trọng "**`LIDAR_OFF` giữ tới khi gửi `LIDAR_ON`**": xem **§7.1**.

**Mục đích:** xe dừng trước cửa thang, quét toàn bộ khoang cabin; chỉ đi vào khi khoang rỗng — tránh xe vào
chặn đường người/hàng đang đi ra.

---

## 2. Vì sao có 40/41 thay cho 36

Mã 36 chọn cảm biến theo **chiều xe đang đặt tại thời điểm chạy bước** (tiến → CBVC5, lùi → CBVC4) nên phụ thuộc
**thứ tự bước** trong plan. Ví dụ trong cabin:

```
ĐÚNG : DIR_BWD (8) → LIDAR_GATE (36) → RUN   → quét cảm biến SAU rồi lùi ra   ✅
SAI  : LIDAR_GATE (36) → DIR_BWD (8) → RUN   → quét cảm biến TRƯỚC (vách cabin) rồi LÙI ra mà không quét phía sau ❌
```

Mã 40/41 **cố định cảm biến** trong chính mã lệnh → không phụ thuộc thứ tự bước, ý định của FMS rõ ràng.
Ngoài ra, từ firmware 2026-12-09 cả 36/40/41 đều **luôn dừng hẳn tại thẻ** (bản cũ: lần đọc đầu trống thì xe đi luôn
không dừng — xe đang chạy chỉ đọc 1 mẫu, dễ lọt người vừa khuất tầm).

> Mã 36 vẫn chạy được (giữ để tương thích), nhưng **khuyến nghị thay toàn bộ bằng 40/41**.

---

## 3. Chi tiết hành vi trên AGV

### 3.1. Trình tự khi xe tới thẻ có bước 40/41

1. Xe đọc RFID thẻ, chạy lần lượt các bước của thẻ **đứng trước** bước 40/41 (VD `LIDAR_ON`, `DIR_BWD`, `SPEED`).
2. Gặp 40/41: xe **phanh dừng** (dừng sau thẻ vài cm do quán tính — xem §6 về vị trí thẻ), vào trạng thái chờ quét.
3. Đọc cảm biến liên tục mỗi vòng lặp (không chặn):
   - **Có tín hiệu** (lần đầu trong lượt) → HMI hiện `Xe ket, kiem tra cam bien truoc` / `...sau`,
     gửi event `lidar_gate_blocked`, state có `errors[LIDAR_BLOCKED]`. Mỗi lần có tín hiệu, bộ đếm 1 giây reset về 0.
   - **Không tín hiệu liên tục ≥ 1000 ms** → xóa HMI, gửi event `lidar_gate_clear` (chỉ khi trước đó từng bị chắn),
     xe tự chạy tiếp.
4. Xe khởi động lại (~0.5 s mở phanh), chạy tiếp các bước **đứng sau** bước 40/41 cùng thẻ, rồi tới thẻ kế.

### 3.2. Trong lúc xe đứng quét

| Tác động | Kết quả |
|---|---|
| FMS gửi `{"c":"run"}` | **Bị bỏ qua** (log `[RUN] Bo qua - dang STATE_WAIT_LIDAR`) |
| Công nhân bấm nút "Tiếp tục" trên xe | **Bị bỏ qua** |
| FMS gửi `{"c":"stop"}` | Xe thoát về **IDLE** (đứng yên, chế độ manual). Muốn đi tiếp phải gửi **plan mới** |
| FMS gửi plan mới | Plan được nạp, **không** làm xe đi ngay; xe vẫn chờ quét. Xem lưu ý §5.3 |
| `LIDAR_OFF` (20) đang bật | **Không ảnh hưởng** — 40/41 vẫn quét (đây là bước kiểm tra chủ động theo plan) |
| Bumper bị chạm | Xe đã đứng yên sẵn; không có xử lý riêng |

### 3.3. Thông số cố định trong firmware

| Thông số | Giá trị | Ghi chú |
|---|---|---|
| Thời gian trống liên tục để đi tiếp | **1000 ms** (`LIDAR_GATE_CLEAR_MS`) | Muốn đổi phải sửa firmware |
| Cảm biến của 40 | CBVC5 (chân 49) — lidar dài phía trước | Tín hiệu `1` = có vật |
| Cảm biến của 41 | CBVC4 (chân 8) — lidar xa phía sau (mức giảm tốc) | Phía sau không có lidar dài nên dùng mức xa nhất hiện có |
| Timeout tự đi | **Không có** | Xe chờ vô hạn tới khi trống hoặc FMS gửi `stop` — FMS tự lo timeout (§5.2) |

> **Chỉ dùng trong plan.** Gửi 40/41 bằng lệnh tức thời `{"c":"action","a":40}` bị bỏ qua.
> Nếu mã không khớp chiều xe đang đặt (VD gửi 41 khi xe đang đặt chiều tiến), xe **vẫn quét đúng cảm biến
> ghi trong mã** và ghi log cảnh báo — nhưng sau đó xe sẽ chạy theo chiều đang đặt, nên FMS phải đặt chiều đúng (§4).

---

## 4. Cách đặt bước trong plan

Định dạng plan giữ nguyên (topic `uagv/v2/{factory}/{agvId}/order`):
`{"c":"plan","id":"<8hex>","ts":<epoch>,"d":[{"t":<tag>,"a":<code>,"v":<value>}, ...]}`.
Các bước cùng thẻ chạy **theo đúng thứ tự trong mảng `d`**.

**Quy tắc thứ tự tại thẻ có 40/41:**
1. Đặt `DIR_FWD (7)` / `DIR_BWD (8)` (nếu cần đổi chiều) **TRƯỚC** 40/41.
2. Đặt `LIDAR_ON (21)` **TRƯỚC** 40/41 nếu đoạn trước đó đang `LIDAR_OFF` (để lidar an toàn hoạt động khi xe chạy tiếp).
3. Đặt 40/41.
4. Các bước còn lại (`SPEED`, `RUN`, …) **SAU** 40/41 — chỉ chạy khi đã quét xong.

### 4.1. Ví dụ — xe tiến vào thang (thẻ sát cửa thang = 120, thẻ trong cabin = 121)

```json
{
  "c": "plan", "id": "e1a2b3c4", "ts": 1767225600,
  "d": [
    {"t": 119, "a": 3,  "v": 0},
    {"t": 120, "a": 21, "v": 0},
    {"t": 120, "a": 40, "v": 0},
    {"t": 120, "a": 4,  "v": 80},
    {"t": 120, "a": 3,  "v": 0},
    {"t": 120, "a": 20, "v": 0},
    {"t": 121, "a": 1,  "v": 0}
  ]
}
```
Tại thẻ 120: bật lidar → **dừng, quét CBVC5 cả khoang** → trống 1 s → giảm tốc 80 → chạy → tắt lidar ngắn để
vào sát cabin → tới thẻ 121 dừng chờ hệ thống (`WAIT_SYS`).

### 4.2. Ví dụ — xe lùi ra khỏi cabin (thẻ cabin = 121)

Xe đang đứng `WAIT_SYS` tại 121. Khi thang tới tầng đích, FMS gửi plan mới bắt đầu từ thẻ 121:
```json
{
  "c": "plan", "id": "f5e6d7c8", "ts": 1767225700,
  "d": [
    {"t": 121, "a": 21, "v": 0},
    {"t": 121, "a": 8,  "v": 0},
    {"t": 121, "a": 41, "v": 0},
    {"t": 121, "a": 3,  "v": 0},
    {"t": 122, "a": 3,  "v": 0}
  ]
}
```
Bật lidar → đặt chiều lùi → **dừng, quét CBVC4 phía sau** → trống 1 s → lùi ra.

---

## 5. Theo dõi trạng thái phía FMS

### 5.1. Field trong state (`uagv/v2/{factory}/{agvId}/state`)

| Tình huống | `driving` | `paused` | `action_info` | `errors[]` | `event` (1 lần) |
|---|---|---|---|---|---|
| Đang dừng quét, vùng quét **trống** (≤ ~1 s) | `false` | `true` | `"idle"` | *(không có LIDAR_BLOCKED)* | — |
| Đang dừng quét, **bị chắn** | `false` | `true` | `"idle"` | `{"errorType":"LIDAR_BLOCKED","errorLevel":"WARNING"}` | `lidar_gate_blocked` (lúc bắt đầu bị chắn) |
| Hết chắn, xe đi tiếp | `true` (sau ~0.5 s) | `false` | `"running"` | LIDAR_BLOCKED biến mất | `lidar_gate_clear` |

Ví dụ gói state lúc bị chắn:
```json
{
  "headerId": 812, "timestamp": "2026-12-09T08:15:02.410Z", "version": "2.0.0",
  "manufacturer": "Vietduc", "serialNumber": "AGV01",
  "orderId": "e1a2b3c4", "lastNodeId": 120, "tag": 120, "prev_tag": 119,
  "status": "auto", "operatingMode": "AUTOMATIC",
  "driving": false, "paused": true,
  "errors": [ { "errorType": "LIDAR_BLOCKED", "errorLevel": "WARNING" } ],
  "action_info": "idle",
  "event": "lidar_gate_blocked"
}
```

> **Độ tin cậy:** `event` là kênh **gửi 1 lần** — Arduino không gửi lặp, mất gói (Wi-Fi/MQTT) là mất.
> **Nguồn sự thật** là `errors[LIDAR_BLOCKED]` + `paused` + `driving` có trong **mọi gói state heartbeat ~1 s**.
> FMS có thể gửi `{"c":"ack_event","d":"lidar_gate_blocked"}` cho đồng bộ với các event khác, nhưng **không bắt buộc**.

### 5.2. Timeout & xử lý khi cabin bị chắn lâu (FMS tự quyết)

Firmware **không có timeout** — xe đứng an toàn tới khi trống. Đề xuất phía FMS:
- Bị chắn (`LIDAR_BLOCKED`) quá **N giây** (VD 60 s) → cảnh báo người vận hành trên giao diện FMS.
- Quá thời gian chờ thang (`elevator_wait_timeout_s` trong quy trình thang máy) → gửi `{"c":"stop"}`, nhả lượt
  thang, rồi gửi plan mới (đi lượt thang sau / đổi đường). Sau `stop`, xe ở IDLE — phải gửi plan mới mới chạy.

### 5.3. Lưu ý khi gửi plan mới lúc xe đang đứng quét

Nếu FMS gửi plan mới **trong lúc** xe đang đứng quét tại thẻ X, khi quét xong xe sẽ chạy lại **từ bước đầu của thẻ X
trong plan mới** — tức nếu plan mới cũng có 40/41 tại X thì xe **quét thêm 1 lượt** (thêm ≥1 s). Không nguy hiểm, chỉ
tốn thời gian. **Khuyến nghị:** khi `paused == true` và có `LIDAR_BLOCKED`/đang ở thẻ có bước gate, **không gửi plan
mới** cho tới khi xe chạy tiếp (`driving == true`) hoặc FMS chủ động `stop`.

---

## 6. Lưu ý về bản đồ / vị trí thẻ

- Xe phanh **sau khi** đọc thẻ nên điểm dừng thực tế lệch **sau thẻ vài cm** (tùy tốc độ — nên giảm tốc ở thẻ trước).
  Đặt thẻ có bước 40 sao cho điểm dừng **vẫn ở ngoài cửa thang**, và vùng quét CBVC5 phủ hết khoang cabin.
- Cài vùng quét lidar (CBVC5 / CBVC4) trên chính cảm biến lidar cho phù hợp kích thước cabin — firmware chỉ đọc tín
  hiệu ON/OFF.

---

## 7. Lidar an toàn thông thường & các thay đổi cùng đợt (2026-12-09) — FMS cần biết

### 7.1. Lidar an toàn thông thường — bật/tắt bằng `LIDAR_ON` (21) / `LIDAR_OFF` (20)

#### a) Lidar thông thường làm gì khi đang BẬT (mặc định lúc khởi động)

Xe có 2 cặp vùng lidar, mỗi đầu 2 mức. Firmware **chỉ xét đầu theo chiều xe đang chạy**:

| Chiều chạy | Vùng GẦN → **dừng khẩn** | Vùng XA → **giảm tốc** |
|---|---|---|
| Tiến | CBVC1 (chân 3) | CBVC2 (chân 6) |
| Lùi | CBVC3 (chân 7) | CBVC4 (chân 8) |

- **Vùng xa có vật** → xe giảm về tốc độ chậm (tốc độ chậm cài trên HMI), bật còi cảnh báo, HMI `VAT CAN XA - GIAM TOC`.
  Hết vật → tự khôi phục tốc độ. **Không gửi event / errors lên FMS** (xe vẫn `driving: true`).
- **Vùng gần có vật** (hoặc bumper chạm) → **dừng khẩn**, event `obstacle`, state có
  `errors[{"errorType":"OBSTACLE","errorLevel":"WARNING"}]`. Xe chỉ chạy lại khi **cả vùng gần lẫn vùng xa** trống
  liên tục **3 giây** → event `obstacle_cleared`, tự chạy tiếp (FMS không cần gửi gì).
- **Bumper** (cảm biến va chạm cơ khí) **luôn hoạt động**, không phụ thuộc lidar bật hay tắt.
- Lúc xe **đang quay 90°** chỉ xét bumper, không xét lidar.

#### b) `LIDAR_OFF` (20) — tắt lidar CẢ 2 CHIỀU

Bỏ qua toàn bộ CBVC1–4 (và cả CBVC5 của chế độ quét xa 38) ở **cả chiều tiến lẫn lùi**. Bumper vẫn hoạt động.
Bước quét cửa thang 36/40/41 **không bị ảnh hưởng** (vẫn quét). Dùng khi xe phải tiến sát vật một cách có chủ đích —
VD lùi móc rơ-moóc, vào sát cabin thang máy, vào trạm sạc.

#### c) Cách gửi

| Cách | Payload | Ghi chú |
|---|---|---|
| Trong plan (khuyên dùng) | `{"t": <tag>, "a": 20, "v": 0}` / `{"t": <tag>, "a": 21, "v": 0}` | Chạy khi xe tới thẻ, theo thứ tự trong mảng `d` |
| Lệnh tức thời (`instantActions`) | `{"c":"action","a":20,"v":0,"id":"<8hex>","ts":<epoch>}` | Có hiệu lực ngay; ACK theo [fms-command-ack.md](fms-command-ack.md) |

#### d) ⚠ Thay đổi 2026-12-09: `LIDAR_OFF` là trạng thái BỀN — **phải gửi `LIDAR_ON` (21) để bật lại**

- **Trước:** mỗi plan mới (windowed — gửi lại mỗi khi xe qua thẻ) tự bật lại lidar → `LIDAR_OFF` tự mất giữa đường
  (VD đang lùi móc rơ-moóc thì lidar sau bật lại, xe dừng/giảm tốc vì thấy rơ-moóc).
- **Nay:** `LIDAR_OFF` giữ qua các plan kế tiếp. Lidar **chỉ bật lại** khi:
  1. gặp bước **`LIDAR_ON` (21)** (trong plan hoặc lệnh tức thời), hoặc
  2. nhận lệnh **`{"c":"run"}`**, hoặc
  3. xe về trạm sạc **`WAIT_CHARGE` (35)**, hoặc
  4. reset/mất điện Arduino (khởi động luôn ở trạng thái lidar BẬT).
- Nếu bước 20/21 nằm trong đoạn plan mà xe **bỏ qua** (RFID đọc sót thẻ, plan mới tới khi xe đã qua bước đó…), firmware
  vẫn áp dụng lại đúng thứ tự → trạng thái lidar khớp với plan.
- **FMS bắt buộc:** đặt `LIDAR_ON` (21) tại thẻ đầu tiên **sau khi hết đoạn** cần tắt lidar. Quên gửi → xe chạy tiếp
  **không có lidar**, chỉ còn bumper bảo vệ.
- State **chưa có field** báo lidar đang bật/tắt → FMS tự ghi nhớ theo các bước đã gửi.

#### e) Ví dụ — lùi móc rơ-moóc rồi kéo đi

```json
{"c":"plan","id":"hk000001","ts":1767225800,"d":[
  {"t": 50, "a": 8,  "v": 0},
  {"t": 50, "a": 20, "v": 0},
  {"t": 50, "a": 3,  "v": 0},
  {"t": 51, "a": 30, "v": 0},
  {"t": 51, "a": 21, "v": 0},
  {"t": 51, "a": 7,  "v": 0},
  {"t": 51, "a": 3,  "v": 0},
  {"t": 52, "a": 3,  "v": 0}
]}
```
Thẻ 50: đặt chiều lùi → **tắt lidar** → lùi. Thẻ 51 (vị trí rơ-moóc): nâng móc → **bật lại lidar** → đặt chiều tiến →
kéo đi. Thiếu bước `21` tại thẻ 51 thì xe kéo rơ-moóc đi mà không có lidar.

### 7.2. Mã mới 38/39 — quét xa khi đang chạy (dự phòng, hiện ít dùng)

| Mã | Tên | Hành vi |
|---|---|---|
| 38 | `LIDAR_DAI_ON` | Khi xe **đi tiến**, nếu CBVC5 có tín hiệu → **dừng khẩn sớm** (event `obstacle`, `errors[OBSTACLE]`); trống liên tục 3 s → tự chạy tiếp (event `obstacle_cleared`). Đi lùi: bỏ qua |
| 39 | `LIDAR_DAI_OFF` | Tắt chế độ trên |

- Khác 40/41: 38 là chế độ **bảo vệ khi đang chạy** (bật một lần, có hiệu lực trên cả đoạn đường), còn 40/41 là **bước
  dừng-kiểm tra tại 1 thẻ**.
- 38 cũng là **trạng thái bền**: giữ tới `39` / `run` / `WAIT_CHARGE` / reset → **FMS phải gửi 39** khi hết đoạn.
- `LIDAR_OFF` (20) đang bật thì 38 cũng bị bỏ qua.
- Dùng được cả trong plan và lệnh tức thời `{"c":"action","a":38,"v":0}`.

---

## 8. Checklist tích hợp cho dev FMS

- [ ] Thay mọi bước `36` bằng `40` (vào thang, đi tiến) / `41` (lùi ra/vào thang).
- [ ] Tại thẻ có 40/41: đặt `DIR_*` và `LIDAR_ON` **trước**, `SPEED`/`RUN` **sau** bước gate.
- [ ] Không gửi `run` để ép xe qua gate (bị bỏ qua); chỉ dùng `stop` khi muốn hủy.
- [ ] Theo dõi `errors[LIDAR_BLOCKED]` + `paused` trong heartbeat (không chỉ dựa vào `event`).
- [ ] Tự đặt timeout cảnh báo/hủy khi bị chắn quá lâu (§5.2).
- [ ] Hạn chế gửi plan mới khi xe đang đứng quét (§5.3).
- [ ] Mọi đoạn có `LIDAR_OFF` (20) phải kết thúc bằng `LIDAR_ON` (21); mọi đoạn có `38` phải kết thúc bằng `39`.

---

## 9. Thử nhanh bằng Mosquitto CLI

```bash
# Theo dõi state
mosquitto_sub -h <broker> -p 8883 -u <user> -P <pass> -t 'uagv/v2/Vietduc/AGV01/state' -v

# Plan 1 thẻ: dừng tại thẻ 120, quét CBVC5, trống 1s thì chạy tới thẻ 121 rồi chờ
mosquitto_pub -h <broker> -p 8883 -u <user> -P <pass> -t 'uagv/v2/Vietduc/AGV01/order' \
  -m '{"c":"plan","id":"gate0001","ts":1767225600,"d":[{"t":120,"a":40,"v":0},{"t":120,"a":3,"v":0},{"t":121,"a":1,"v":0}]}'

# Hủy khi đang đứng quét
mosquitto_pub -h <broker> -p 8883 -u <user> -P <pass> -t 'uagv/v2/Vietduc/AGV01/instantActions' \
  -m '{"c":"stop","id":"stp00001","ts":1767225660}'
```

Log Serial Arduino (115200) tương ứng: `[LIDAR_GATE] Dung tai the 120, quet CBVC5 (truoc)` →
(`[LIDAR_GATE] Bi chan -> cho het vat can`) → `[LIDAR_GATE] Trong lien tuc -> chay tiep`.

---

## 10. Điều kiện triển khai

- **Cần nạp lại firmware Arduino Mega** (bản 2026-12-09 trở đi). **Không cần** sửa/nạp lại ESP32-C5 (ESP chỉ forward).
- Không đổi format JSON plan/state; chỉ thêm Action Code 38/39/40/41 và đổi hành vi 20/36 như mô tả.
