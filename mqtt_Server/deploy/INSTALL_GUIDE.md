# Hướng dẫn cài đặt AGVmqtt Server

## ⚡ CÀI NHANH — dành cho đội triển khai (Windows)

**Cần có:** máy Windows 10/11 có internet và đã cài **Git**. Không cần biết lập trình.

**Bước 1 — Lấy mã nguồn** (mở PowerShell, chạy 1 lần):
```
git clone https://github.com/TOT-TNG/AGV_Slam.git AGVmqtt
```
(Kho riêng tư: khi hỏi đăng nhập, dùng tài khoản GitHub được cấp quyền và mã truy cập cá nhân do quản trị viên đưa.)

**Bước 2 — Cài tất cả bằng 1 lần bấm:** mở thư mục `AGVmqtt\mqtt_Server\deploy`, **bấm đúp `CAI_DAT.bat`**,
bấm **Yes** khi Windows hỏi quyền quản trị rồi chờ khoảng 10–20 phút. Script tự làm hết:

| Việc script tự làm | |
|---|---|
| Cài Python, PostgreSQL, Mosquitto (nếu máy chưa có) | ✔ |
| Cài thư viện, tạo database, **nạp sẵn bản đồ và mẫu quy trình** | ✔ |
| Ghi địa chỉ máy này làm địa chỉ broker cho xe | ✔ |
| Đăng ký server + giao diện web chạy nền, tự bật cùng Windows | ✔ |
| Mở firewall (1883, 8000, 8050) và tự kiểm tra | ✔ |

Chỉ có thể bị hỏi **tối đa 2 câu**: (1) máy có nhiều địa chỉ mạng → gõ **số** của địa chỉ nối với xe;
(2) máy đã có PostgreSQL từ trước với mật khẩu khác → nhập mật khẩu `postgres` của máy đó.

**Bước 3 — Đọc bảng KẾT QUẢ ở cuối:**
- Toàn `[OK]` → mở trình duyệt vào **http://localhost:8050**. Xong.
- Có dòng `[LOI]` → dòng đó **ghi rõ phải tải phần mềm gì ở đâu**. Tải và cài xong, **bấm đúp `CAI_DAT.bat`
  lần nữa** (phần đã xong tự bỏ qua, chạy lại bao nhiêu lần cũng an toàn). Danh sách phần mềm tải tay: mục 1.

**Sau khi cài:** trỏ từng xe và thang máy tới địa chỉ broker của máy này, cổng 1883 (mục 11).

**Cập nhật lên bản mới:** bấm đúp **`CAP_NHAT.bat`** (cùng thư mục), bấm Yes. Sau đó trên trình duyệt bấm Ctrl+F5.

**Dựng máy mới giống hệt máy cũ** (cả cấu hình đã chỉnh, không chỉ bản đồ mẫu): làm Bước 1–2 rồi theo mục 4B.

> Phần còn lại của tài liệu (từ mục 1) là **tham khảo cho người kỹ thuật**: cài tay từng bước, Linux,
> xử lý sự cố. Đội triển khai thường không cần đọc.

---

Tài liệu này hướng dẫn cài đặt server AGVmqtt lên 1 máy mới (Windows hoặc Linux),
đóng vai trò máy trung gian: **1 card mạng có internet** (Web UI/mobile/Telegram)
+ **1 card mạng local không internet** (giao tiếp trực tiếp với AGV qua MQTT).

---

## 1. Yêu cầu hệ thống và danh sách phần mềm cần tải

### 1.1. Phần mềm bắt buộc trên máy server

Script cài đặt (mục 3) tự tải những phần mềm này nếu máy chưa có. **Nếu script báo
lỗi** (máy không có `winget`/`apt-get`, IT khoá cửa hàng ứng dụng, không có internet…)
thì tải và cài tay theo bảng dưới rồi chạy lại script — script tự bỏ qua phần đã có.

| Phần mềm | Phiên bản | Dùng để | Tải ở đâu |
|---|---|---|---|
| **Git** | 2.40+ (đang dùng 2.53) | Lấy và cập nhật mã nguồn từ GitHub | https://git-scm.com/downloads (Windows: Git for Windows; Linux: `sudo apt-get install git`) |
| **Python** | 3.10 trở lên (máy dev đang dùng 3.10; script tự cài 3.12). Khi cài trên Windows **tick "Add python.exe to PATH"** | Chạy `mqtt_Server` và `Web_UI` | https://www.python.org/downloads/ — winget: `Python.Python.3.12` |
| **PostgreSQL** | 13 trở lên (máy dev dùng 18, script tự cài 16). Ghi nhớ mật khẩu user `postgres` đặt lúc cài | Cơ sở dữ liệu `TOT_AGV` | https://www.postgresql.org/download/ — winget: `PostgreSQL.PostgreSQL.16` |
| **Eclipse Mosquitto** | 2.x (máy dev dùng 2.0.22) | MQTT broker nói chuyện với AGV | https://mosquitto.org/download/ — winget: `EclipseFoundation.Mosquitto` — Linux: `sudo apt-get install mosquitto` |

Linux (Debian/Ubuntu) cần thêm `python3-venv` và `python3-pip`. Windows cần
**PowerShell 5.1 trở lên** (có sẵn từ Windows 10) và quyền Administrator khi cài service.

### 1.2. Phần mềm tự tải về trong quá trình cài (tải tay nếu bị lỗi mạng)

| Phần mềm | Phiên bản | Khi nào cần | Script tự tải từ | Nếu tải lỗi |
|---|---|---|---|---|
| **NSSM** (chạy server thành Windows service) | 2.24 | Mục 8, Windows | https://nssm.cc/release/nssm-2.24.zip | Giải nén, copy `win64\nssm.exe` (hoặc `win32`) vào `mqtt_Server\deploy\nssm.exe`, chạy lại script |
| **frpc** (đường hầm về VPS, chỉ khi dùng app mobile/giám sát từ xa) | 0.62.1 | `cloud_gateway/factory/deploy_frpc.ps1` | https://github.com/fatedier/frp/releases (file `frp_0.62.1_windows_amd64.zip`) | Giải nén `frpc.exe` vào thư mục script chờ, ghi phiên bản vào `.frp_version` |
| **Thư viện Python** | theo `mqtt_Server/requirements.txt` (FastAPI, uvicorn, Dash, paho-mqtt, asyncpg, psycopg2, Pillow…) | Mục 3/4, script tạo venv rồi `pip install -r requirements.txt` | https://pypi.org | Máy không có internet: tải `wheel` trên máy khác (`pip download -r requirements.txt -d wheels`) rồi `pip install --no-index --find-links wheels -r requirements.txt` |

Thư viện đọc file DXF cho bản vẽ CAD (`dxf-parser`) đã nằm sẵn trong mã nguồn
(`Web_UI/glass_app/vendor/`) — **không cần tải thêm, không cần internet**.

### 1.3. Phần mềm tuỳ chọn

| Phần mềm | Dùng để |
|---|---|
| Trình duyệt Chrome/Edge bản mới | Mở Web UI (nên dùng Chrome; sau khi cập nhật bấm **Ctrl+F5**) |
| Tài khoản Telegram bot | Báo lỗi qua Telegram (cần card mạng có internet) |
| Docker + Flutter 3.24.5 (chỉ trên VPS) | Dựng app mobile web — xem `DEPLOY_MOBILE_WEB.md` |
| `pg_dump`/`psql` (đi kèm PostgreSQL) | Sao lưu và phục hồi cơ sở dữ liệu (mục 4 và `deploy/db_backup/`) |

### 1.4. Phần cứng / mạng

- 2 card mạng nếu triển khai theo mô hình trung gian internet + local.
- Cổng cần mở: **1883** (MQTT, broker), **8000** (API), **8050** (giao diện web).
---

## 2. Chuẩn bị mạng (2 card mạng)

1. Card **internet**: cắm/kết nối bình thường, dùng cho Web UI từ xa, app mobile,
   Telegram bot (báo lỗi).
2. Card **local** (nối AGV): đặt **IP tĩnh** cố định, ví dụ `<IP-tĩnh>/24` —
   **không dùng DHCP**, vì IP đổi mỗi lần cắm lại sẽ làm sai cấu hình broker.
   - Windows: Control Panel → Network Connections → chọn card → Properties →
     IPv4 → Use the following IP address → điền IP tĩnh.
   - Linux: cấu hình qua Netplan/NetworkManager tuỳ distro.
3. Ghi lại đúng IP tĩnh này — sẽ dùng ở bước 6 và bước 9.

---

## 2A. Lấy mã nguồn (clone nhánh `main`)

Trên GitHub **chỉ có đúng một nhánh `main`** — đây là bản đầy đủ và ổn định, cũng là
bản được clone về mọi nhà máy và VPS. Các nhánh thử nghiệm chỉ nằm trên máy lập trình,
không đưa lên GitHub, nên máy nhà máy **không bao giờ** chạy nhánh nào khác `main`.

Lần đầu (kho là private → khi git hỏi đăng nhập, dùng tài khoản GitHub có quyền với tổ
chức và **Personal Access Token** quyền đọc kho thay cho mật khẩu):

```
git clone https://github.com/TOT-TNG/AGV_Slam.git AGVmqtt
cd AGVmqtt
git branch --show-current          (phải in ra: main)
```

> Nếu máy đã có sẵn thư mục chạy thật thì **không clone đè**; dùng lệnh cập nhật ở mục 9.

**Các file cấu hình riêng của từng máy** — `git pull` không được ghi đè chúng:
- `mqtt_Server/mqtt_mode.json` (địa chỉ/tài khoản broker, môi trường nhà máy). File này
  đang được git theo dõi, nên sau khi chỉnh địa chỉ trên máy nhà máy hãy chạy một lần:
  ```
  git update-index --skip-worktree mqtt_Server/mqtt_mode.json
  ```
  (hoàn tác bằng `--no-skip-worktree`). Trên máy lập trình **không commit** file này.
- Thư mục `maps/` (ảnh bản đồ, bản vẽ CAD `.cad.json`) và cơ sở dữ liệu `TOT_AGV` —
  nằm ngoài git; chuyển sang máy khác bằng cách copy thư mục `maps/` và phục hồi backup
  (mục 4).
- `.venv/` và `deploy/nssm.exe` — sinh ra lúc cài, không có trong kho.

---

## 3. Cài đặt tự động (khuyến nghị)

> **Windows: dùng `CAI_DAT.bat` (xem phần "Cài nhanh" ở đầu tài liệu)** — nó làm trọn gói mọi việc từ mục 3 đến
> mục 10 (cài phần mềm, database, dữ liệu mẫu, địa chỉ broker, dịch vụ chạy nền, firewall). `install.bat` bên dưới
> chỉ là bản rút gọn (không đăng ký dịch vụ, không mở firewall), giữ lại cho người kỹ thuật.

Toàn bộ nằm trong `mqtt_Server/deploy/`. Script tự cài Python/PostgreSQL/Mosquitto
(nếu máy chưa có), tạo virtualenv, cài package, tạo database + bảng cần thiết.

### Windows (PowerShell, quyền Administrator khuyến nghị)

```
cd mqtt_Server
deploy\install.bat
```

Giữ lại danh sách AGV đã lưu mặc định. Muốn DB hoàn toàn trống:
```
deploy\install.bat --no-seed
```

### Linux

```
cd mqtt_Server
bash deploy/install.sh
```

### Dữ liệu mẫu (bản đồ, mẫu quy trình) tự được đẩy vào PostgreSQL

Cuối bước cài (`setup.py`), script **tự nạp dữ liệu mẫu** vào database mới: toàn bộ bản đồ
(node, cạnh, thẻ, tầng, thang/khu vực lưu trong bản đồ) và mẫu quy trình giao việc. Dữ liệu nằm
trong `mqtt_Server/deploy/seed/` (`seed_schema.sql` + `seed_data.sql`).

- **Chỉ nạp khi database chưa có bản đồ nào** — chạy lại script hay cập nhật hệ thống **không
  bao giờ ghi đè** dữ liệu nhà máy đã chỉnh.
- **Không** gồm dữ liệu riêng từng nhà máy: xe thật (`agv_devices`), lệnh/lịch sử/log, lịch chạy
  tự động, tài khoản người dùng, tích hợp (khoá API/token), WiFi, danh mục thang máy, và thư
  mục `maps/` (ảnh nền, bản vẽ CAD).
- Nạp trong một giao dịch: lỗi thì không có gì được ghi, máy vẫn chạy bình thường (chỉ chưa có
  bản đồ mẫu) và in cách chạy lại.
- Bỏ qua bước này: chạy thẳng `python deploy/setup.py --no-map-seed` (thay cho `install.bat`).
- Cập nhật dữ liệu mẫu (**chỉ làm trên máy lập trình**, sau khi đã xoá bớt bản đồ thử): xem mục 4C.

> Nếu máy không dùng Debian/Ubuntu (không có `apt-get`), tự cài Python3
> (kèm `python3-venv`, `python3-pip`), PostgreSQL, Mosquitto trước, rồi chạy
> thẳng `python3 deploy/setup.py`.

> **Có sẵn file backup đầy đủ dữ liệu (AGV/bản đồ/lịch trình đã cấu hình)?**
> Sau khi script tạo xong database rỗng, phục hồi thẳng bằng backup thay vì dùng
> seed mặc định — xem mục "Phục hồi nhanh từ bản backup đầy đủ" ở Bước 4 bên dưới.

---

## 4. Cài đặt thủ công (nếu không dùng script)

1. Cài Python, PostgreSQL, Mosquitto theo hướng dẫn chính thức của từng phần mềm.
2. Tạo virtualenv + cài package:
   ```
   python -m venv .venv
   .venv\Scripts\pip install -r requirements.txt      (Windows)
   .venv/bin/pip install -r requirements.txt           (Linux)
   ```
3. Tạo database `TOT_AGV` (hoặc tên khác, nhớ khớp với bước 6) rồi chạy:
   ```
   psql -U postgres -d TOT_AGV -f deploy/schema_core.sql
   psql -U postgres -d TOT_AGV -f deploy/seed_agv_devices.sql   (tuỳ chọn — giữ AGV cũ)
   ```
4. **Nạp dữ liệu mẫu** (bản đồ + mẫu quy trình) — cài PostgreSQL tay thì phải tự chạy lệnh này
   (đặt mật khẩu `postgres` vào biến `PGPASSWORD` hoặc dùng `pgpass.conf`; `PGDATABASE` nếu
   không dùng tên `TOT_AGV`):
   ```
   python deploy/load_seed.py                       (Windows: .venv\Scripts\python.exe deploy\load_seed.py)
   ```
   Hoặc thuần `psql`: `psql -U postgres -d TOT_AGV -f deploy/seed/seed_schema.sql` rồi
   `psql -U postgres -d TOT_AGV --single-transaction -f deploy/seed/seed_data.sql`.
   `load_seed.py` tự tìm `psql`, bỏ qua nếu database đã có bản đồ, và nạp trong một giao dịch.

### Phục hồi nhanh từ bản backup đầy đủ (khuyến nghị nếu đã có sẵn)

Nếu đã có file backup đầy đủ database (`deploy/backup/TOT_AGV_full_backup.sql` — export
từ máy đã cấu hình sẵn AGV/bản đồ/lịch trình/tích hợp...), **bỏ qua bước 3 ở trên**
(không cần chạy `schema_core.sql`/`seed_agv_devices.sql`) — phục hồi thẳng bằng file backup:

1. Tạo database rỗng (tên phải khớp bước 6, mặc định `TOT_AGV`):
   ```
   createdb -U postgres TOT_AGV
   ```
2. Phục hồi toàn bộ dữ liệu (bảng + cấu hình AGV/bản đồ/lịch trình/tích hợp) từ backup:
   ```
   psql -U postgres -d TOT_AGV -f deploy/backup/TOT_AGV_full_backup.sql
   ```
   File backup đã có sẵn `--clean --if-exists` nên chạy lại nhiều lần vẫn an toàn (tự
   xoá bảng cũ trước khi tạo lại, không báo lỗi "already exists").

Sau bước này, máy mới đã có ĐẦY ĐỦ AGV/bản đồ/lịch trình/tích hợp y hệt máy gốc — không
cần cấu hình lại gì thêm (ngoại trừ IP mạng ở bước 6, luôn phải chỉnh riêng theo từng máy).

> **Khuyến nghị:** dùng sao lưu tự động hằng ngày ở mục **4B** thay vì bản `.sql` tĩnh này.

> **Tạo bản backup mới** (từ máy đang chạy, sau khi đã cấu hình xong, để mang đi cài máy
> khác): chạy lệnh sau trên máy nguồn (thay đúng đường dẫn `deploy/backup/` của máy đó):
> ```
> pg_dump -U postgres -d TOT_AGV --no-owner --no-privileges --clean --if-exists -f deploy/backup/TOT_AGV_full_backup.sql
> ```
> Lệnh sẽ hỏi mật khẩu Postgres nếu chưa cấu hình `.pgpass`/`pgpass.conf` — nhập bình
> thường, không ảnh hưởng gì.

---

## 4B. Sao lưu tự động hằng ngày và phục hồi lên server mới

Bộ công cụ nằm trong `mqtt_Server/deploy/db_backup/` (chi tiết đầy đủ: `db_backup/README.md`).
Mỗi nhà máy tự sao lưu **chỉ database `TOT_AGV` của máy đó** mỗi ngày lúc 02:00 (file
`<mã-nhà-máy>_TOT_AGV_<ngày>_<giờ>.dump` + file `.json` ghi sha256), giữ bản trên máy
nhà máy và chép lên VPS vào thư mục + tài khoản SFTP riêng của nhà máy. Dùng bản này để
dựng **server mới giống hệt server cũ** (AGV, bản đồ, lịch trình, hàng đợi lệnh, tích hợp…).

> Bản `deploy/backup/TOT_AGV_full_backup.sql` ở mục 4 chỉ là ảnh chụp một lần, **đã cũ**.
> Dựng server mới nên dùng bản `.dump` mới nhất ở đây.

### A. Bật sao lưu tự động trên máy đang chạy (mỗi nhà máy làm một lần)

Trên máy nhà máy, PowerShell Administrator, trong `mqtt_Server\deploy\db_backup`:
1. `copy backup_config.example.psd1 backup_config.psd1` rồi sửa: `FactorySlug` (mã nhà máy,
   đúng `frp_host` đã khai trên VPS), `PgBin` (thư mục `bin` của PostgreSQL), `LocalDir`
   (**nên là ổ khác** ổ cài hệ thống/CSDL), `VpsHost`, `VpsUser` (phải là `bk_<FactorySlug>`)
   và mật khẩu `postgres`. File này chứa mật khẩu nên **không commit** (đã có trong `.gitignore`).
2. `powershell -ExecutionPolicy Bypass -File setup_key.ps1` → in ra khoá công khai; gửi cho
   người quản trị VPS chạy: `sudo bash vps_setup_backup.sh add <mã-nhà-máy> '<khoá công khai>'`.
3. Chạy thử: `powershell -ExecutionPolicy Bypass -File backup_factory.ps1`, xem
   `<LocalDir>\backup.log` (mã thoát 0 = xong; 2 = đã sao lưu trên máy nhưng chưa chép được lên VPS).
4. Đặt lịch mỗi ngày: `powershell -ExecutionPolicy Bypass -File register_backup_task.ps1`
   (máy tắt lúc 02:00 thì chạy bù khi bật lại).
5. Kiểm tra trên VPS: `sudo bash vps_setup_backup.sh status` — cảnh báo nếu bản mới nhất quá
   36 giờ. VPS giữ ít nhất 7 bản mới nhất mỗi nhà máy và xoá bản quá 60 ngày.

### B. Dựng server mới từ bản sao lưu

1. Cài server mới theo mục 3 (script tạo database rỗng) **nhưng chưa chạy server/service**.
2. Lấy file `.dump` + `.json` mới nhất của đúng nhà máy: trên VPS ở
   `/srv/agv-backups/bk_<mã-nhà-máy>/`, hoặc từ `LocalDir` của máy cũ nếu còn. Chép vào máy mới
   (SFTP/ổ USB). Có thể làm bước A (khoá SSH riêng cho máy mới) để máy mới tự tải được.
3. Trên máy mới tạo `db_backup\backup_config.psd1` với **cùng `FactorySlug` và `DatabaseName`**
   như máy cũ (công cụ từ chối phục hồi nếu file thuộc nhà máy/database khác, hoặc sha256 không khớp).
4. **Thử trước** (vào database tạm `tot_agv_restore_test`, không đụng database thật):
   `powershell -ExecutionPolicy Bypass -File restore_factory.ps1 -DumpFile <đường-dẫn.dump>`
   rồi xoá database thử khi xong.
5. **Phục hồi thật** (dừng `mqtt_Server` và Web_UI trước; sẽ phải gõ lại mã nhà máy để xác nhận):
   `powershell -ExecutionPolicy Bypass -File restore_factory.ps1 -DumpFile <đường-dẫn.dump> -Live`
6. **Copy thư mục `maps/`** từ máy cũ sang (ảnh bản đồ, bản vẽ CAD `.cad.json`): sao lưu database
   **không** gồm các file này. Máy cũ hỏng/mất thì phải có bản copy `maps/` từ trước — nên
   đặt thư mục `maps/` vào lịch sao lưu file riêng của nhà máy.
7. Chỉnh `mqtt_mode.json` theo mạng của máy mới (mục 6), rồi khởi động server (mục 7/8).
8. Xác nhận: đăng nhập web, thấy đủ AGV và bản đồ; xe online; `git log -1` đúng phiên bản.

### C. Kiểm tra định kỳ

- **Thử phục hồi** vào database tạm mỗi tháng một lần (bước B.4) để chắc chắn bản sao dùng được.
- Theo dõi `backup.log` và lệnh `status` trên VPS; bản sao quá 36 giờ là có sự cố.
- Trước mỗi lần cập nhật hệ thống (mục 9), chạy tay `backup_factory.ps1` để có bản sao mới nhất.

---

## 4C. Cập nhật gói dữ liệu mẫu (chỉ trên máy lập trình)

Khi bản đồ chuẩn thay đổi và muốn các máy cài mới nhận được bản mới:
1. Trên máy lập trình, **xoá các bản đồ thử** không muốn đóng gói (trong trình soạn bản đồ).
2. `set PGPASSWORD=...` rồi `python deploy/make_seed.py` — chỉ **đọc** database, ghi lại hai file
   trong `deploy/seed/`.
3. Commit hai file đó lên `main`. Kho GitHub phải để **private**: bản đồ là dữ liệu bố trí nhà máy.

Chỉnh bản đồ ở nhà máy khác (không commit) **không ảnh hưởng** gói mẫu, và gói mẫu không bao giờ
ghi đè bản đồ đang có trên máy nhà máy. Muốn thêm/bớt bảng đóng gói, sửa danh sách `SEED_TABLES`
trong `deploy/seed_tools.py` (không đưa bảng chứa khoá, mật khẩu hay token).

---

## 5. Cấu hình broker MQTT (Mosquitto)

Copy `deploy/mosquitto.conf.template` vào đúng vị trí cấu hình Mosquitto rồi
khởi động lại dịch vụ:

- **Windows**: đè vào `C:\Program Files\mosquitto\mosquitto.conf`, sau đó
  `Restart-Service mosquitto` (hoặc qua `services.msc`).
- **Linux**: copy vào `/etc/mosquitto/conf.d/agvmqtt.conf`, sau đó
  `sudo systemctl restart mosquitto`.

Nội dung mặc định: lắng nghe port **1883** trên mọi card mạng, **không TLS**,
`allow_anonymous true` (cho phép nối ẩn danh).

Server vẫn gửi kèm tài khoản đã cấu hình ở mục 6 khi kết nối; broker ẩn danh chấp
nhận cả hai cách. **Nếu bạn bật xác thực** (`allow_anonymous false` + `password_file`),
tạo user trên broker và dùng **cùng một user/mật khẩu** cho server, xe và thang máy —
mật khẩu chỉ nhập ở `mqtt_mode.json` / màn hình cài đặt, không ghi vào tài liệu hay git.

Kiểm tra broker đã lắng nghe đúng chưa:
```powershell
Get-NetTCPConnection -LocalPort 1883
Test-NetConnection -ComputerName <IP-card-local> -Port 1883
```
`TcpTestSucceeded` phải là `True`.

---

## 6. Cấu hình server

Địa chỉ broker phụ thuộc mạng từng nhà máy nên **không nằm trong code**. Thứ tự ưu tiên
khi server tìm broker: **`mqtt_Server/mqtt_mode.json` (mục `local`) > biến môi trường
`MQTT_BROKER`/`MQTT_PORT`/`MQTT_USER`/`MQTT_PASS` > mặc định (`localhost:1883`)**.

1. Mở `mqtt_Server/mqtt_mode.json`, đặt mục `local` đúng **IP tĩnh của card local** đã đặt
   ở mục 2, cổng `1883`, user/mật khẩu nếu broker có xác thực (để trống = nối ẩn danh).
   Cấu trúc:
   ```json
   {"mode": "local", "local": {"host": "<IP-card-local>", "port": 1883, "user": "…", "password": "…"}, "factory": "…"}
   ```
   Chỉ sửa trường cần đổi, giữ nguyên các trường còn lại. Cũng có thể đổi ngay trên giao
   diện (trang cài đặt) — giá trị được ghi lại vào chính file này.

   ⚠️ **Port luôn là `1883`** (plain, không TLS) cho broker local — **không đổi
   thành `8883`**, đó là port riêng cho broker cloud (TLS).

2. **Khởi động lại server** để đọc lại file (server chỉ đọc file này lúc khởi động).
   Đổi địa chỉ broker (ví dụ máy server được cấp IP mới) cũng phải làm lại các bước 1–2
   **và** trỏ lại địa chỉ broker trong cấu hình từng AGV, thang máy (mục 11).

3. Giữ `mqtt_mode.json` ngoài git theo hướng dẫn ở mục 2A.
---

## 7. Chạy thử server

```
.venv\Scripts\python.exe main.py        (Windows)
.venv/bin/python3 main.py               (Linux)
```

Log mong đợi (không có dòng `Broker connect error`):
```
[MQTT] Connected with result code 0
[MQTT] Subscribed (LINE v2): uagv/v2/+/+/state
...
[SUCCESS] TOÀN BỘ HỆ THỐNG SẴN SÀNG! (MQTT + DB + Dashboard + Real-time)
```

Nếu thấy `[MQTT] Broker connect error: timed out` hoặc `actively refused` →
xem mục **11. Xử lý sự cố** bên dưới.

Giao diện web: `http://<IP-bất-kỳ-của-máy>:8050` (các trang ở `/app/...`). Cổng `8000` là
API/server điều phối — Web UI (8050) gọi tới đó nên cả hai đều phải chạy.

---

## 8. Chạy nền tự động (khuyến nghị cho máy sản xuất)

Chạy thử ở bước 7 thành công rồi mới làm bước này.

> ⚠️ **Chỉ cần làm 1 LẦN DUY NHẤT cho mỗi máy**, không phải chạy lại mỗi khi
> có bản cập nhật. Đây là bước "đăng ký" service — Windows/Linux sẽ tự nhớ
> vĩnh viễn, tự khởi động lại cùng máy mãi mãi mà không cần chạy lại các lệnh
> ở mục này. Muốn nạp code mới cho service đã cài, dùng script **cập nhật**
> ở Bước 9 (`update_windows.ps1` / `update_linux.sh`) — script đó tự restart
> service có sẵn, không cần cài lại từ đầu.

### Windows (dùng NSSM, quyền Administrator)
```
powershell -ExecutionPolicy Bypass -File deploy\install_service_windows.ps1
```
Script tự tải `nssm.exe` về `deploy\` (không phụ thuộc `winget` — nhiều máy
nhà máy không có sẵn), tạo service tên `AGVmqttServer` — tự khởi động cùng
Windows, tự restart nếu crash — rồi tự kiểm tra ngay tại chỗ (đọc trạng thái
service + xác nhận port 8000 đã lắng nghe), báo PASS/FAIL rõ ràng.
Log: `deploy\service_stdout.log` / `service_stderr.log`.

Gỡ bỏ: `deploy\nssm.exe remove AGVmqttServer confirm`

**Web UI (Dash, port 8050)** — cài thêm service riêng (tương tự cơ chế trên,
dùng chung `nssm.exe` đã tải), để dashboard cũng tự chạy nền/tự khởi động
cùng Windows, không cần mở PowerShell mở sẵn:
```
powershell -ExecutionPolicy Bypass -File deploy\install_service_webui_windows.ps1
```
Service tên `AGVWebUI`, phụ thuộc `AGVmqttServer` (khởi động sau). Log:
`deploy\service_webui_stdout.log` / `service_webui_stderr.log`.
Gỡ bỏ: `deploy\nssm.exe remove AGVWebUI confirm`

Chạy thử tay (không cài service, chỉ để test nhanh) cả 2 cùng lúc:
`deploy\run_all.ps1` — tự mở 2 cửa sổ PowerShell riêng cho `mqtt_Server`
và `Web_UI`.

### Linux (systemd)
```
sudo bash deploy/install_service_linux.sh
```
Kiểm tra: `sudo systemctl status agvmqtt` — Log: `journalctl -u agvmqtt -f`

Gỡ bỏ: `sudo systemctl disable --now agvmqtt`

**Web UI (Dash, port 8050)** — cài thêm service riêng (tương tự cơ chế trên,
dùng chung venv đã tạo sẵn):
```
sudo bash deploy/install_service_webui_linux.sh
```
Service tên `agv-webui`. Kiểm tra: `sudo systemctl status agv-webui` — Log:
`journalctl -u agv-webui -f`

Gỡ bỏ: `sudo systemctl disable --now agv-webui && sudo rm /etc/systemd/system/agv-webui.service`

Chạy thử tay (không cài service, chỉ để test nhanh) cả 2 cùng lúc trên Windows:
`deploy\run_all.ps1` — tự mở 2 cửa sổ PowerShell riêng cho `mqtt_Server`
và `Web_UI`. Trên Linux chạy tay bằng 2 terminal riêng (hoặc `&`/`tmux`) tương tự.

---

## 9. Cập nhật hệ thống (không cần cài lại từ đầu)

Sau lần cài đầu tiên, khi có code mới (git pull về, hoặc copy file cập nhật
thủ công), **không cần lặp lại toàn bộ Bước 3 lẫn Bước 8** (không cần cài lại
Python/PostgreSQL/Mosquitto, không tạo lại venv, không tạo lại database,
không cài lại service) — chỉ cần chạy script cập nhật ở mục này, nó tự nạp
code mới lên venv/service đã có sẵn từ Bước 8. **Đây mới là bước bạn sẽ chạy
lặp lại thường xuyên** mỗi khi có bản mới, khác với Bước 8 (chỉ 1 lần).

### Windows
```powershell
cd mqtt_Server
powershell -ExecutionPolicy Bypass -File deploy\update_windows.ps1
```

### Linux
```bash
cd mqtt_Server
bash deploy/update_linux.sh
```

**Trước khi cập nhật:**
- Chọn lúc xe rảnh (khởi động lại server làm xe mất kết nối tạm thời; hàng đợi lệnh đã
  lưu trong cơ sở dữ liệu và tự khôi phục sau khi lên lại).
- Sao lưu cơ sở dữ liệu (`deploy/db_backup/` hoặc `pg_dump`, mục 4).
- Kiểm tra đang ở nhánh `main` (`git branch --show-current`) và không có sửa đổi dở
  (`git status`) — script chỉ chạy `git pull` trên nhánh đang đứng.

Cả 2 script đều làm chung 1 quy trình:
1. `git pull` code mới nhất (nếu thư mục gốc là git repo; nếu cập nhật bằng
   copy file thủ công thì copy đè **trước** khi chạy script)
2. Cài lại `requirements.txt` vào **venv đã có sẵn** — chỉ cài thêm/nâng cấp
   gói thay đổi, không tạo venv mới
3. Chạy lại `schema_core.sql` — an toàn tuyệt đối (`CREATE TABLE IF NOT
   EXISTS`), **không xoá/mất dữ liệu**, chỉ đề phòng schema có thêm cột/bảng mới
4. Tự restart 2 service (`AGVmqttServer`/`AGVWebUI` trên Windows,
   `agvmqtt`/`agv-webui` trên Linux) để nạp code mới — bỏ qua service nào
   chưa cài

**Sau khi cập nhật:**
1. Xác nhận đúng phiên bản: `git log -1 --oneline`.
2. Server không tự nạp lại code Python — nếu không dùng service thì **dừng và chạy lại**
   `main.py` (cả `mqtt_Server` lẫn `Web_UI` nếu `Web_UI/*.py` đổi). File giao diện tĩnh
   (`Web_UI/glass_app/*.html`, `*.js`) không cần restart nhưng trình duyệt phải tải lại
   bằng **Ctrl+F5**.
3. Xem log khởi động không có dòng lỗi (`[SUCCESS] TOÀN BỘ HỆ THỐNG SẴN SÀNG!`).
4. Cột/bảng mới trong cơ sở dữ liệu do server tự tạo khi khởi động — không cần chạy tay.
5. VPS: chỉ cần `git pull` rồi `bash cloud_gateway/update_vps.sh` khi thay đổi nằm ở
   `cloud_gateway/` hoặc app mobile; thay đổi chỉ ở `mqtt_Server`/`Web_UI` không cần
   cập nhật VPS (xem `CLOUD_GATEWAY_DEPLOYMENT.md`).

> Script **không đụng vào dữ liệu AGV/bản đồ/lịch trình đã cấu hình**. Muốn
> đồng bộ dữ liệu mới từ máy khác (không phải code), dùng riêng mục "Phục hồi
> nhanh từ bản backup đầy đủ" ở Bước 4, không lẫn với bước cập nhật này.

---

## 10. Mở firewall để truy cập từ máy khác trong LAN

Mặc định firewall chặn port lạ từ máy khác kết nối tới. Muốn máy khác trong
cùng mạng LAN mở được Web UI (bản đồ/cấu hình AGV) và Dashboard thống kê,
chạy trên **máy server**:

### Windows (PowerShell quyền Administrator)
```powershell
New-NetFirewallRule -DisplayName "AGVmqtt Web (8000)" -Direction Inbound -Protocol TCP -LocalPort 8000 -Action Allow
New-NetFirewallRule -DisplayName "AGVmqtt Dashboard (8050)" -Direction Inbound -Protocol TCP -LocalPort 8050 -Action Allow
```

### Linux (ufw — nếu dùng firewall khác như firewalld thì đổi lệnh tương ứng)
```bash
sudo ufw allow 8000/tcp comment "AGVmqtt Web"
sudo ufw allow 8050/tcp comment "AGVmqtt Dashboard"
```

Sau đó từ máy khác cùng LAN, mở trình duyệt vào:
- `http://<IP-máy-server>:8000` — bản đồ AGV, cấu hình bản đồ, quản lý AGV
- `http://<IP-máy-server>:8050` — dashboard thống kê

(`<IP-máy-server>` là IP thật của card mạng LAN trên máy server — xem bằng
`ipconfig`/`ip addr`, **không dùng `localhost`** khi truy cập từ máy khác.)

Nếu vẫn không vào được từ máy khác sau khi mở firewall, kiểm tra theo thứ tự:
1. `ping <IP-máy-server>` từ máy client — xác nhận thông mạng.
2. Cả 2 máy cùng subnet (ví dụ cùng dải `x.x.x.*`).
3. Router/switch trung gian không chặn port nội bộ (hiếm gặp trong LAN thường).

---

## 11. Cấu hình AGV vật lý

Với mỗi AGV:
1. Bật AGV, kết nối WiFi vào access point riêng của AGV (`configAGV`).
2. Vào `192.168.4.1` trên trình duyệt.
3. Điền:
   - **Broker**: đúng IP tĩnh card local ở bước 2 (vd `<IP-tĩnh>`)
   - **Port**: `1883`
   - **TLS**: tắt (nếu màn hình có tuỳ chọn TLS khoá port về 8883, tắt TLS trước)
   - **Username/Password**: để trống
4. Lưu, AGV sẽ khởi động lại và tự kết nối vào broker.

---

## 12. Tạo bản đồ

Nếu đã có layout vẽ sẵn bằng draw.io: vào **Create Map** trên Web UI, bấm
**"📐 Import draw.io"**, chọn file (phải export dạng **không nén** — draw.io:
File → Export as → XML, bỏ tick "Compressed"). Hệ thống tự tạo node (theo nhãn
số thẻ) + cạnh nối. Cấu hình hành động từng node (loại vị trí, tổ, vai trò
rơ-moóc...) và lưu bản đồ như bình thường sau khi import.

Sau đó vào **Quản lý AGV** → chọn AGV → tab Cấu hình → gán bản đồ vừa tạo.

**Bản vẽ CAD làm nền (tuỳ chọn):** trong trình soạn bản đồ mở menu **📐 CAD** → *Nhập bản vẽ
CAD (.dxf)* (cần file DXF, đơn vị mét hoặc chọn hệ số khi nhập). Bản vẽ được lưu theo từng
tầng trong thư mục `maps/` (file `.cad.json`) — **không nằm trong git**; khi chuyển sang
máy khác phải copy cả thư mục `maps/`. Nên nhập CAD **trước** rồi mới vẽ node; bản đồ đã có
node thì kiểm tra lại vị trí so với bản vẽ. Bản vẽ nhà máy là tài liệu nội bộ, không đưa
lên git hay dịch vụ bên ngoài.

---

## 13. Xử lý sự cố thường gặp

| Triệu chứng | Nguyên nhân thường gặp | Cách kiểm tra / sửa |
|---|---|---|
| `Broker connect error: timed out` | IP trong `MQTT_BROKER` không khớp IP thật của card local | `ipconfig`/`ip addr` kiểm tra IP card local hiện tại, sửa lại cho khớp |
| `Broker connect error: ... actively refused` | Sai **port** (vd để 8883 thay vì 1883) hoặc Mosquitto chưa chạy | Kiểm tra `Get-Service mosquitto` / `systemctl status mosquitto`, xác nhận port `1883` |
| AGV không hiện online dù broker đã kết nối | AGV vật lý chưa cấu hình đúng broker/port, hoặc TLS đang bật sai port | Kiểm tra lại bước 11; thử `mosquitto_sub -h <ip> -t "uagv/v2/+/+/state"` xem có tin nào tới không |
| Lỗi Telegram `getaddrinfo failed` lúc khởi động | Card internet chưa có mạng lúc server khởi động | Bình thường, không ảnh hưởng AGV/MQTT — bot **không tự retry**, cần khởi động lại server sau khi có internet |
| `[UNIFIED_MQTT] init warning ... UTF-8 BOM` | File cấu hình có BOM ở đầu file (thường do lưu bằng Notepad trên Windows) | Không chặn hệ thống chạy (non-fatal), có thể bỏ qua |
| App báo thiếu bảng khi chạy trên DB mới | Chưa chạy `schema_core.sql` (2 bảng `agv_devices`/`agv_tasks` không tự tạo) | Chạy lại `deploy/setup.py` hoặc `psql -f deploy/schema_core.sql` |
| Máy khác trong LAN không mở được Web UI/Dashboard (nhưng `localhost` trên máy server vẫn vào bình thường) | Firewall chặn port 8000/8050 từ máy khác | Làm theo bước 10 (`New-NetFirewallRule`/`ufw` cho 2 port) |
| `git pull` báo xung đột/"local changes would be overwritten" ở `mqtt_mode.json` | File cấu hình riêng của máy bị git theo dõi | `git update-index --skip-worktree mqtt_Server/mqtt_mode.json` rồi pull lại (mục 2A); nếu đã sửa dở thì sao lưu file, `git stash`, pull, rồi chép lại giá trị host |
| Sau cập nhật giao diện vẫn như cũ / thiếu nút mới | Trình duyệt dùng bản cache cũ, hoặc chưa restart server | Ctrl+F5; kiểm tra `git log -1` và restart server (mục 9) |
| Script cài báo không tìm thấy `winget`/`apt-get` hoặc tải NSSM thất bại | Máy chặn cửa hàng ứng dụng / không có internet | Tải tay theo bảng mục 1, cài xong chạy lại script |
| `pip install` lỗi khi cài `psycopg2` | Thiếu bản dựng sẵn cho phiên bản Python hoặc thiếu công cụ biên dịch | Dùng Python 3.10–3.12 (có sẵn bản dựng), hoặc cài `psycopg2-binary` thay thế |
| Bản đồ mất bản vẽ CAD/ảnh sau khi chuyển máy | Thư mục `maps/` không đi theo git | Copy lại thư mục `maps/` từ máy cũ (mục 2A) |
