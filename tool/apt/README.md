# Kho apt của Trạm in EasyPOS

Khách Ubuntu / Debian cài và nhận bản mới bằng `apt`:

```
curl -fsSL https://minhtung263.github.io/print_agent/apt-install.sh | sudo bash
sudo apt update && sudo apt upgrade     # các lần sau
```

Kho được dựng trong workflow `pages.yml` (từ 3 bản phát hành gần nhất), ký GPG, đưa lên GitHub Pages
tại `/apt/`. Sau mỗi lần phát hành, job `release` tự gọi lại `pages.yml`.

## Thiết lập một lần

1. Tạo khoá ký (máy bất kỳ có gpg), **không** đặt hết hạn quá ngắn:
   ```
   gpg --quick-generate-key "EasyPOS Print Agent <it@congty.vn>" rsa3072 sign never
   gpg --list-secret-keys --keyid-format long      # lấy KEYID
   gpg --armor --export-secret-keys KEYID > apt-private.asc
   ```
2. Trong GitHub → Settings → Secrets and variables → Actions, thêm:
   - `APT_GPG_PRIVATE_KEY`: nội dung `apt-private.asc`
   - `APT_GPG_PASSPHRASE`: mật khẩu khoá (bỏ trống nếu không đặt)
3. Bật Pages: Settings → Pages → Source: GitHub Actions (đã bật cho trang thử in).
4. Chạy workflow **Pages** bằng tay (Run workflow), hoặc phát hành bản mới.

Lưu khoá riêng cẩn thận: mất khoá thì khách phải tải lại khoá công khai mới.
Dựng thử trên Linux: `tool/apt/build_repo.sh <thư mục .deb> out/apt <KEYID>`.
