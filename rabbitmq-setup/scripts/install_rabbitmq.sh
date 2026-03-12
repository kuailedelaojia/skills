#!/usr/bin/env bash
set -euo pipefail

if [[ ${EUID:-$(id -u)} -ne 0 ]]; then
  echo "请用 sudo 运行此脚本"
  exit 1
fi

apt update
apt install -y rabbitmq-server
rabbitmq-plugins enable rabbitmq_management
systemctl enable rabbitmq-server
systemctl restart rabbitmq-server

sleep 10

if ! rabbitmqctl list_users | awk '{print $1}' | grep -qx guest; then
  rabbitmqctl add_user guest guest
fi

rabbitmqctl set_user_tags guest administrator
rabbitmqctl set_permissions -p / guest ".*" ".*" ".*"

echo 'loopback_users = none' > /etc/rabbitmq/rabbitmq.conf
systemctl restart rabbitmq-server
sleep 8

echo "=== RabbitMQ 状态 ==="
systemctl is-active rabbitmq-server || true
rabbitmqctl status || true

echo "=== 监听端口 ==="
ss -ltnp | grep -E '(:15672|:5672)' || true

echo "=== 本机访问地址 ==="
echo "http://127.0.0.1:15672"
IP=$(hostname -I | awk '{print $1}')
if [[ -n "${IP}" ]]; then
  echo "http://${IP}:15672"
fi
