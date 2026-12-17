#!/usr/bin/env bash
# Chạy TRÊN VPS (sudo). Nơi cất bản sao lưu cơ sở dữ liệu của từng nhà máy, mỗi nhà máy MỘT thư mục + MỘT tài khoản riêng.
#   sudo bash vps_setup_backup.sh add <mã_nhà_máy> '<khóa_công_khai_ssh>'   # thêm nhà máy (chạy lại cũng được)
#   sudo bash vps_setup_backup.sh status                                      # xem bản mới nhất của từng nhà máy
#   sudo bash vps_setup_backup.sh prune                                       # dọn bản cũ (cũng chạy tự động mỗi ngày)
#
# PHẠM VI (không đụng tới dự án khác trên VPS):
#   - chỉ tạo/đụng: /srv/agv-backups, các user bk_<mã>, /etc/ssh/agv-backup-keys, 1 file drop-in sshd
#     (/etc/ssh/sshd_config.d/50-agv-backup.conf, chỉ áp dụng cho nhóm agvbackup), 1 file cron (/etc/cron.d/agv-backup-prune).
#   - KHÔNG dùng/không kết nối PostgreSQL hay bất kỳ database nào trên VPS; chỉ lưu file.
#   - mỗi tài khoản bk_<mã> chỉ thấy thư mục của chính nó (chroot, chỉ SFTP, không có shell): nhà máy A không đọc/ghi được bản của nhà máy B.
set -euo pipefail

ROOT=/srv/agv-backups
GROUP=agvbackup
KEYS=/etc/ssh/agv-backup-keys
DROPIN=/etc/ssh/sshd_config.d/50-agv-backup.conf
KEEP_DAYS="${KEEP_DAYS:-60}"     # xóa bản cũ hơn số ngày này
KEEP_MIN="${KEEP_MIN:-7}"        # nhưng luôn giữ ít nhất số bản mới nhất này của mỗi nhà máy

die() { echo "LỖI: $*" >&2; exit 1; }
[ "$(id -u)" -eq 0 ] || die "cần chạy bằng sudo."

prune() {
  [ -d "$ROOT" ] || return 0
  for d in "$ROOT"/bk_*/incoming; do
    [ -d "$d" ] || continue
    # bỏ qua KEEP_MIN bản mới nhất, trong phần còn lại chỉ xóa bản quá KEEP_DAYS ngày
    ls -1t "$d"/*.dump 2>/dev/null | tail -n +$((KEEP_MIN + 1)) | while read -r f; do
      if [ -n "$(find "$f" -mtime +"$KEEP_DAYS" -print 2>/dev/null)" ]; then
        rm -f -- "$f" "${f%.dump}.json"; echo "đã xóa bản cũ: $f"
      fi
    done
    find "$d" -name '*.part' -mtime +2 -delete 2>/dev/null || true     # file chép dở
  done
}

status() {
  [ -d "$ROOT" ] || { echo "Chưa có $ROOT (chưa thêm nhà máy nào)."; return 0; }
  printf '%-14s %-6s %-10s %-28s\n' "NHÀ MÁY" "SỐ BẢN" "BẢN MỚI" "MỚI NHẤT (tuổi)"
  for d in "$ROOT"/bk_*/incoming; do
    [ -d "$d" ] || continue
    slug=$(basename "$(dirname "$d")"); slug=${slug#bk_}
    n=$(ls -1 "$d"/*.dump 2>/dev/null | wc -l)
    last=$(ls -1t "$d"/*.dump 2>/dev/null | head -n1 || true)
    if [ -n "$last" ]; then
      age=$(( ( $(date +%s) - $(stat -c %Y "$last") ) / 3600 ))
      warn=""; [ "$age" -gt 36 ] && warn="  <-- QUÁ CŨ (>36 giờ), kiểm tra máy nhà máy"
      printf '%-14s %-6s %-10s %-28s%s\n' "$slug" "$n" "$(du -h "$last" | cut -f1)" "$(basename "$last") (${age}h)" "$warn"
    else
      printf '%-14s %-6s %-10s %s\n' "$slug" 0 "-" "chưa có bản nào"
    fi
  done
  echo; df -h "$ROOT" | tail -n1 | awk '{print "Ổ đĩa chứa sao lưu: đã dùng " $3 "/" $2 " (" $5 ")"}'
}

add() {
  slug="${1:-}"; pub="${2:-}"
  [[ "$slug" =~ ^[a-z0-9_]{3,32}$ ]] || die "mã nhà máy '$slug' không hợp lệ (chữ thường/số/gạch dưới, 3-32 ký tự)."
  [[ "$pub" =~ ^(ssh-ed25519|ssh-rsa|ecdsa-sha2-nistp256)\ [A-Za-z0-9+/=]+(\ .*)?$ ]] || die "khóa công khai không đúng dạng (một dòng bắt đầu bằng ssh-ed25519 ...). Nhớ đặt trong dấu nháy đơn."
  [[ "$pub" != *$'\n'* ]] || die "khóa công khai phải là MỘT dòng."
  u="bk_${slug}"; home="$ROOT/$u"

  grep -q 'sshd_config.d' /etc/ssh/sshd_config || die "/etc/ssh/sshd_config không có dòng 'Include /etc/ssh/sshd_config.d/*.conf'; thêm dòng đó ở đầu file rồi chạy lại (script không tự sửa file cấu hình SSH chính)."

  getent group "$GROUP" >/dev/null || groupadd --system "$GROUP"
  id "$u" >/dev/null 2>&1 || useradd --system --gid "$GROUP" --home-dir "$home" --no-create-home --shell /usr/sbin/nologin "$u"

  # thư mục chroot phải thuộc root và không ai khác ghi được; chỉ thư mục con incoming thuộc về user
  mkdir -p "$home/incoming"
  chown root:root "$ROOT" "$home"; chmod 755 "$ROOT" "$home"
  chown "$u:$GROUP" "$home/incoming"; chmod 700 "$home/incoming"

  mkdir -p "$KEYS"; chown root:root "$KEYS"; chmod 755 "$KEYS"
  printf '%s\n' "$pub" > "$KEYS/$u"; chown root:root "$KEYS/$u"; chmod 644 "$KEYS/$u"

  new=$(mktemp)
  cat > "$new" <<CONF
# Tạo bởi vps_setup_backup.sh: chỉ áp dụng cho nhóm $GROUP (tài khoản sao lưu của từng nhà máy), không ảnh hưởng người dùng khác.
Match Group $GROUP
    ChrootDirectory $ROOT/%u
    ForceCommand internal-sftp -u 077
    AuthorizedKeysFile $KEYS/%u
    PasswordAuthentication no
    PubkeyAuthentication yes
    AllowTcpForwarding no
    X11Forwarding no
    PermitTTY no
    PermitTunnel no
Match all
CONF
  old=""; [ -f "$DROPIN" ] && old=$(mktemp) && cp "$DROPIN" "$old"
  install -m 644 -o root -g root "$new" "$DROPIN"; rm -f "$new"
  if ! sshd -t 2>/tmp/agv_sshd_err; then
    echo "Cấu hình SSH không hợp lệ, hoàn tác (không ảnh hưởng SSH hiện tại):"; cat /tmp/agv_sshd_err
    if [ -n "$old" ]; then install -m 644 "$old" "$DROPIN"; else rm -f "$DROPIN"; fi
    exit 1
  fi
  systemctl reload ssh 2>/dev/null || systemctl reload sshd 2>/dev/null || die "không nạp lại được dịch vụ SSH; chạy tay: sudo systemctl reload ssh"
  [ -n "$old" ] && rm -f "$old"

  cat > /etc/cron.d/agv-backup-prune <<CRON
# dọn bản sao lưu cũ mỗi ngày (giữ >= $KEEP_MIN bản mới nhất mỗi nhà máy, xóa bản quá $KEEP_DAYS ngày)
30 3 * * * root KEEP_DAYS=$KEEP_DAYS KEEP_MIN=$KEEP_MIN /bin/bash $(readlink -f "$0") prune >> /var/log/agv-backup-prune.log 2>&1
CRON
  chmod 644 /etc/cron.d/agv-backup-prune
  echo "Xong. Nhà máy '$slug': tài khoản $u, thư mục $home/incoming. Máy nhà máy chép bằng: sftp (vào thư mục incoming)."
  echo "Kiểm tra từ máy nhà máy:  sftp -i <khóa> $u@<VPS>   rồi gõ: ls"
}

case "${1:-}" in
  add) shift; add "$@" ;;
  status) status ;;
  prune) prune ;;
  *) sed -n '2,15p' "$0"; exit 1 ;;
esac
