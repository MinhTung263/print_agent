#!/usr/bin/env bash
# Dựng kho apt (Debian/Ubuntu) từ các gói .deb, ký bằng GPG, để đưa lên GitHub Pages.
#
#   tool/apt/build_repo.sh <thư mục chứa .deb> <thư mục ra> <GPG key id hoặc email>
#
# Cần: apt-ftparchive (gói apt-utils), gpg. Khoá riêng đã nhập sẵn trong gpg (CI: APT_GPG_PRIVATE_KEY).
# Kết quả (đưa nguyên thư mục ra thành https://<pages>/apt/):
#   pool/main/*.deb
#   dists/stable/{Release,InRelease,Release.gpg}, dists/stable/main/binary-amd64/Packages(.gz)
#   easypos-print-agent.gpg   khoá công khai (dạng nhị phân, cho `signed-by=`)
# Mật khẩu khoá (nếu có): biến môi trường GPG_PASSPHRASE.
set -euo pipefail

DEBS="${1:?thiếu thư mục .deb}"; OUT="${2:?thiếu thư mục ra}"; KEY="${3:?thiếu GPG key}"
rm -rf "$OUT"; mkdir -p "$OUT/pool/main" "$OUT/dists/stable/main/binary-amd64"
cp "$DEBS"/*.deb "$OUT/pool/main/"

cd "$OUT"
apt-ftparchive packages pool/main > dists/stable/main/binary-amd64/Packages
gzip -9kf dists/stable/main/binary-amd64/Packages


RELCONF="$(mktemp)"
cat > "$RELCONF" <<'CONF'
APT::FTPArchive::Release::Origin "EasyPOS";
APT::FTPArchive::Release::Label "Tram in EasyPOS";
APT::FTPArchive::Release::Suite "stable";
APT::FTPArchive::Release::Codename "stable";
APT::FTPArchive::Release::Architectures "amd64";
APT::FTPArchive::Release::Components "main";
APT::FTPArchive::Release::Description "Kho apt cua Tram in EasyPOS";
CONF
apt-ftparchive -c "$RELCONF" release dists/stable > dists/stable/Release

GPG=(gpg --batch --yes --pinentry-mode loopback --local-user "$KEY")
[ -n "${GPG_PASSPHRASE:-}" ] && GPG+=(--passphrase "$GPG_PASSPHRASE")
"${GPG[@]}" --clearsign -o dists/stable/InRelease dists/stable/Release
"${GPG[@]}" --armor --detach-sign -o dists/stable/Release.gpg dists/stable/Release
gpg --batch --export "$KEY" > easypos-print-agent.gpg
echo "Kho apt xong: $(ls pool/main | wc -l) gói"
