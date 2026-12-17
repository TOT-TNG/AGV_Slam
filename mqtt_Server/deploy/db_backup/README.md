# Sao lưu cơ sở dữ liệu nhà máy lên VPS

Mỗi nhà máy tự sao lưu **chỉ database của mình** (`TOT_AGV` trên máy đó) mỗi ngày, chép lên VPS vào **thư mục + tài khoản riêng** của nhà máy.
Không dùng `pg_dumpall`, không động tới database khác. Trên VPS chỉ lưu file, không kết nối PostgreSQL nào.

## Chống lẫn nhà máy / dự án khác (nhiều lớp)
1. Tên file chứa mã nhà máy: `songcong3_TOT_AGV_2026-12-17_0200.dump` (+ `.json` ghi nhà máy, database, sha256).
2. Tài khoản VPS `bk_<mã>` bị nhốt (chroot) vào `/srv/agv-backups/bk_<mã>`, chỉ SFTP, không shell: nhà máy A không thấy/ghi được thư mục nhà máy B.
3. `backup_factory.ps1` từ chối chạy nếu `VpsUser` không đúng `bk_<FactorySlug>`.
4. `restore_factory.ps1` từ chối phục hồi nếu file thuộc nhà máy/database khác cấu hình máy, hoặc sha256 không khớp.

## Cài đặt (mỗi nhà máy làm một lần)
**Trên máy nhà máy (PowerShell Administrator), trong thư mục này:**
1. `copy backup_config.example.psd1 backup_config.psd1` rồi sửa: `FactorySlug` (đúng `frp_host` của nhà máy, vd `songcong3`/`vietduc`), `PgPassword`, `LocalDir` (nên là ổ khác), `VpsUser = bk_<mã>`.
2. `powershell -ExecutionPolicy Bypass -File setup_key.ps1` → in ra khóa công khai.
3. Gửi khóa đó cho người quản trị VPS (bước dưới).

**Trên VPS (sudo):** `sudo bash vps_setup_backup.sh add songcong3 'ssh-ed25519 AAAA... agv-backup-...'`
(lần đầu cần `Include /etc/ssh/sshd_config.d/*.conf` có trong `/etc/ssh/sshd_config`; script kiểm tra `sshd -t` và tự hoàn tác nếu cấu hình lỗi.)

**Quay lại máy nhà máy:**
4. `powershell -ExecutionPolicy Bypass -File backup_factory.ps1` chạy thử → xem `<LocalDir>\backup.log`.
5. `powershell -ExecutionPolicy Bypass -File register_backup_task.ps1` đặt lịch mỗi ngày 02:00 (máy tắt lúc đó thì chạy bù khi bật lại; chưa chép được lên VPS thì lần sau chép bù).

## Kiểm tra và phục hồi
- VPS: `sudo bash vps_setup_backup.sh status` (cảnh báo nếu bản mới nhất quá 36 giờ). VPS giữ ≥7 bản mới nhất mỗi nhà máy và xóa bản quá 60 ngày.
- **Thử phục hồi định kỳ** (vào database `tot_agv_restore_test`, không đụng database thật): `restore_factory.ps1 -DumpFile <file.dump>`.
- Phục hồi thật khi mất dữ liệu: dừng `mqtt_Server` và Web_UI, chép bản từ VPS về, `restore_factory.ps1 -DumpFile <file> -Live` (phải gõ lại mã nhà máy để xác nhận).
- `backup_config.psd1` chứa mật khẩu: đã nằm trong `.gitignore`, đừng commit.
