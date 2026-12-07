"""
Cập nhật gateway + app web lên VPS từ máy Windows. SSH sẽ hỏi mật khẩu 2 lần.

    python cloud_gateway/deploy_update.py              # cả hai
    python cloud_gateway/deploy_update.py gateway      # chỉ gateway
    python cloud_gateway/deploy_update.py mobile       # chỉ app web
    python cloud_gateway/deploy_update.py --pack-only  # chỉ đóng gói, không gửi
"""
import hashlib
import io
import subprocess
import sys
import tarfile
import tempfile
from pathlib import Path

VPS = "root@iot.tot360.com.vn"
ROOT = Path(__file__).resolve().parent.parent
APP = "MobileApp_TOT/app_tot"
GATEWAY = "cloud_gateway/gateway/gateway.py"
APP_SKIP = ("android/", "ios/", "linux/", "macos/", "windows/", "test/", "build/")


def git(*args) -> bytes:
    return subprocess.run(["git", "-C", str(ROOT), *args], check=True, capture_output=True).stdout


def lf(data: bytes) -> bytes:
    return data.replace(b"\r\n", b"\n")


def add(tar: tarfile.TarFile, name: str, data: bytes) -> None:
    info = tarfile.TarInfo(name)
    info.size = len(data)
    tar.addfile(info, io.BytesIO(data))


def pack(path: Path) -> None:
    # Mã băm các bản gateway.py từng commit: VPS đang chạy bản nào lạ (sửa tay) thì không ghi đè
    commits = git("log", "--format=%H", "--", GATEWAY).decode().split()
    known = {hashlib.sha256(lf(git("show", f"{c}:{GATEWAY}"))).hexdigest() for c in commits}
    known.add(hashlib.sha256(lf((ROOT / GATEWAY).read_bytes())).hexdigest())

    listed = git("ls-files", "-z", "--cached", "--others", "--exclude-standard", "--", APP)
    with tarfile.open(path, "w:gz") as tar:
        add(tar, "gateway.py", lf((ROOT / GATEWAY).read_bytes()))
        add(tar, "known.sha256", ("\n".join(sorted(known)) + "\n").encode())
        add(tar, "update_vps.sh", lf((ROOT / "cloud_gateway/update_vps.sh").read_bytes()))
        for name in listed.decode("utf-8").split("\0"):
            rel = name[len(APP) + 1:]
            if rel and not rel.startswith(APP_SKIP) and (ROOT / name).is_file():
                tar.add(ROOT / name, f"app_tot/{rel}")


def main() -> None:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")   # console Windows mặc định không in được tiếng Việt
    args = sys.argv[1:]
    package = Path(tempfile.gettempdir()) / "agv-update.tgz"
    pack(package)
    print(f"Đã đóng gói: {package} ({package.stat().st_size // 1024} KB)")
    if "--pack-only" in args:
        return
    what = args[0] if args else "all"
    if what not in ("all", "gateway", "mobile"):
        sys.exit("Tham số: gateway | mobile | all")

    subprocess.run(["scp", str(package), f"{VPS}:/root/agv-update.tgz"], check=True)
    remote = ("rm -rf /root/agv-update && mkdir -p /root/agv-update && "
              "tar -xzf /root/agv-update.tgz -C /root/agv-update && "
              f"bash /root/agv-update/update_vps.sh {what}")
    sys.exit(subprocess.run(["ssh", VPS, remote]).returncode)


if __name__ == "__main__":
    main()
