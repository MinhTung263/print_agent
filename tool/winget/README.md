# winget — `winget install EasyPOS.PrintAgent`

Khách Windows cài bằng một dòng, không qua cảnh báo SmartScreen của trình duyệt và cập nhật bằng
`winget upgrade`.

## Lần đầu (làm tay một lần)

1. Phát hành một bản (tag `vX.Y.Z`) để có `update.json` trong Release.
2. Tạo bộ manifest:
   ```
   python3 tool/winget/make_manifests.py update.json out/winget
   ```
3. Kiểm tra: `winget validate --manifest out/winget` (trên Windows), thử `winget install --manifest out/winget`.
4. Gửi vào kho chung: dùng [wingetcreate](https://github.com/microsoft/winget-create)
   `wingetcreate submit out/winget` (cần GitHub PAT), hoặc tự mở Pull Request vào
   `microsoft/winget-pkgs` với thư mục `manifests/e/EasyPOS/PrintAgent/<phiên bản>/`.
5. Chờ bot và người duyệt của Microsoft (thường vài ngày). Bộ cài chưa ký số vẫn có thể qua, nhưng ký số
   giúp duyệt nhanh hơn.

## Các bản sau (tự động)

Thêm secret `WINGET_TOKEN` (GitHub PAT, quyền `public_repo`) vào repo. Mỗi khi đẩy tag `v*`, job `winget` trong
`ci.yml` chạy `wingetcreate update` gửi PR bản mới. Chưa có secret thì job bỏ qua.

Mã nhận diện gói: `EasyPOS.PrintAgent`. `ProductCode` khớp `AppId` trong `easypos_print_agent.iss` (đổi AppId là
winget coi như app khác).
