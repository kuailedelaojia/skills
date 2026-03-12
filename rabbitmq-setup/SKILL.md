---
name: rabbitmq-setup
description: 在 Ubuntu/Linux 机器上安装并配置 RabbitMQ。用于用户要求搭建 RabbitMQ、启用 management 管理后台、开放 15672/5672、设置 guest/guest、允许远程访问、设置开机自启动，或需要快速排查 RabbitMQ 服务状态时使用。
---

# RabbitMQ Setup

按下面顺序执行，尽量直接走确定性步骤，少试错。

## 1. 安装

优先使用 apt：

```bash
sudo apt update
sudo apt install -y rabbitmq-server
```

安装后会自动注册 systemd 服务。

## 2. 启用管理后台并设置开机自启

```bash
sudo rabbitmq-plugins enable rabbitmq_management
sudo systemctl enable rabbitmq-server
sudo systemctl restart rabbitmq-server
```

## 3. 等待服务完全启动

RabbitMQ 初次启动可能要十几秒。先检查：

```bash
sudo systemctl is-active rabbitmq-server
sudo rabbitmqctl status
```

如果 `rabbitmqctl` 报 `node not running`，先等 10-20 秒再试，不要立刻误判失败。

## 4. 配置 guest 远程访问

默认 `guest` 只允许本机登录。若用户明确要求任意地址可访问，写入：

```bash
echo 'loopback_users = none' | sudo tee /etc/rabbitmq/rabbitmq.conf >/dev/null
sudo systemctl restart rabbitmq-server
```

然后设置 guest 权限：

```bash
sudo rabbitmqctl set_user_tags guest administrator
sudo rabbitmqctl set_permissions -p / guest ".*" ".*" ".*"
```

如果 `guest` 不存在，再补：

```bash
sudo rabbitmqctl add_user guest guest
sudo rabbitmqctl set_user_tags guest administrator
sudo rabbitmqctl set_permissions -p / guest ".*" ".*" ".*"
```

## 5. 验证监听端口

```bash
sudo ss -ltnp | grep 15672
sudo ss -ltnp | grep 5672
curl -I http://127.0.0.1:15672/
```

期望：
- 15672 管理后台监听成功
- 5672 AMQP 监听成功
- HTTP 返回 `200 OK`

## 6. 获取访问地址

本机：

```bash
http://127.0.0.1:15672
```

局域网 IP：

```bash
hostname -I | awk '{print $1}'
```

拼成：

```text
http://<局域网IP>:15672
```

## 7. 常见问题

### `rabbitmqctl` 报 node not running

先检查：

```bash
sudo systemctl status rabbitmq-server --no-pager -l
sudo journalctl -u rabbitmq-server -n 80 --no-pager
```

很多时候只是还在启动中。

### 15672 打不开

检查：
- management 插件是否启用
- 服务是否已启动
- 是否监听 `0.0.0.0:15672`
- 本机防火墙/UFW 是否拦截

### 想允许外部访问 guest

确认 `/etc/rabbitmq/rabbitmq.conf` 包含：

```text
loopback_users = none
```

## 8. 回答用户时要包含

至少说明：
- 已安装完成
- 用户名/密码
- 15672 后台地址
- 5672 AMQP 端口
- 是否已设置开机自启动
- 是否已允许远程访问

## 9. 本次验证过的有效流程

这台机器上已验证成功的关键命令顺序：

```bash
sudo apt update
sudo apt install -y rabbitmq-server
sudo rabbitmq-plugins enable rabbitmq_management
sudo systemctl restart rabbitmq-server
sudo systemctl enable rabbitmq-server
sudo rabbitmqctl set_permissions -p / guest ".*" ".*" ".*"
echo 'loopback_users = none' | sudo tee /etc/rabbitmq/rabbitmq.conf >/dev/null
sudo systemctl restart rabbitmq-server
sudo ss -ltnp | grep 15672
curl -I http://127.0.0.1:15672/
```

如果用户没有特别要求，不要擅自改密码；若用户明确指定 guest/guest，就按要求保留。
