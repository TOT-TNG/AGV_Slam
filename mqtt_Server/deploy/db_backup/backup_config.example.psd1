# Sao chép file này thành backup_config.psd1 rồi điền cho đúng nhà máy. KHÔNG commit backup_config.psd1 (đã có trong .gitignore).
@{
    # Mã nhà máy: chữ thường/số/gạch dưới, 3-32 ký tự. Dùng đúng frp_host trong cloud_gateway/gateway/factories.json
    # (vd songcong3, vietduc). Mã này nằm trong tên file sao lưu và quyết định thư mục riêng trên VPS.
    FactorySlug   = 'songcong3'

    DatabaseName  = 'TOT_AGV'                                   # CHỈ sao lưu đúng cơ sở dữ liệu này
    PgBin         = 'C:\Program Files\PostgreSQL\18\bin'        # thư mục chứa pg_dump.exe, pg_restore.exe, psql.exe
    PgHost        = 'localhost'
    PgPort        = 5432
    PgUser        = 'postgres'
    PgPassword    = ''                                          # mật khẩu PostgreSQL của máy này (bỏ trống nếu đã có pgpass.conf)

    LocalDir      = 'D:\agv_backups'                            # nơi giữ bản sao lưu trên máy nhà máy (nên là ổ KHÁC ổ cài hệ thống/CSDL)
    KeepLocalDays = 14                                          # giữ bản trên máy nhà máy bao nhiêu ngày

    # Chép lên VPS (để trống VpsHost = chỉ sao lưu trên máy, không chép đi)
    VpsHost       = 'iot.tot360.com.vn'
    VpsPort       = 22
    VpsUser       = 'bk_songcong3'                              # PHẢI là bk_<FactorySlug>; mỗi nhà máy một tài khoản riêng trên VPS
    SshKey        = 'C:\agv_backup\id_ed25519'                  # khóa riêng (tạo bằng setup_key.ps1)
}
