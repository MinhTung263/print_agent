# Broker MQTT riêng (Singapore) cho Trạm in

Broker công khai `broker.emqx.io` đặt ở Mỹ (~300 ms một chiều từ Việt Nam). Một broker riêng
ở Singapore còn ~30–50 ms, lệnh in tới Agent nhanh hơn hẳn. Máy chủ nhỏ nhất (1 vCPU / 1 GB,
~5 USD/tháng — DigitalOcean, Vultr, AWS Lightsail, Google Cloud đều có vùng Singapore) là đủ.

## Dựng

1. Tạo máy chủ Ubuntu ở **Singapore**, cài Docker. Mở cổng 80 và 443.
2. Trỏ một tên miền (VD `mqtt.congty.vn`) về IP máy chủ; sửa tên miền trong `Caddyfile`.
3. Tạo mật khẩu (thay `MAT_KHAU`):
   ```
   docker run --rm -v "$PWD":/w eclipse-mosquitto:2 mosquitto_passwd -b -c /w/passwd easypos MAT_KHAU
   ```
4. `docker compose up -d`
5. Thử: mở `https://mqtt.congty.vn/` → thấy `ok`.

## Dùng

Mọi máy gửi và Agent của cùng công ty phải cùng broker.

- **Agent máy tính / app EasyPOS:** build với
  `--dart-define=PRINT_BROKER_WSS=wss://mqtt.congty.vn/mqtt --dart-define=PRINT_BROKER_WSS_PORT=443 --dart-define=PRINT_BROKER_USER=easypos --dart-define=PRINT_BROKER_PASSWORD=MAT_KHAU`
- **Trang web thử in:** mở một lần
  `.../index.html?broker=wss://mqtt.congty.vn/mqtt&user=easypos&pass=MAT_KHAU` (trang nhớ lại;
  `?broker=` để rỗng sẽ về broker công khai).

Mosquitto chỉ có một nút nên không gặp chuyện "cụm nhiều máy chủ" của broker công khai (việc
giành lệnh giữa các Agent cũng ổn định hơn).
