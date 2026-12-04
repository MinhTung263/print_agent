#!/usr/bin/env bash
# Thêm kho apt của Trạm in EasyPOS rồi cài. Chạy:
#   curl -fsSL https://minhtung263.github.io/print_agent/apt-install.sh | sudo bash
set -euo pipefail
BASE="https://minhtung263.github.io/print_agent/apt"
install -d -m 0755 /usr/share/keyrings
curl -fsSL "$BASE/easypos-print-agent.gpg" -o /usr/share/keyrings/easypos-print-agent.gpg
echo "deb [arch=amd64 signed-by=/usr/share/keyrings/easypos-print-agent.gpg] $BASE stable main" \
  > /etc/apt/sources.list.d/easypos-print-agent.list
apt-get update
apt-get install -y easypos-print-agent
echo "Xong. Mở 'Tram in EasyPOS' trong menu ung dung. Cap nhat sau nay: sudo apt update && sudo apt upgrade"
