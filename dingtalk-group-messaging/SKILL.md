---
name: 钉钉群消息发送
description: 识别钉钉群的真实 openConversationId 并发送群消息。当需要给钉钉群发送消息、或者群消息发送失败需要排查时使用。适用于使用 dingtalk-connector 插件的 OpenClaw 环境。
---

# 钉钉群消息发送

## 问题背景

钉钉群消息发送的关键难点：**群号 ≠ openConversationId**

- **群号**：用户可见的数字 ID（如 `154405026525`）
- **openConversationId**：钉钉 API 真正需要的群会话 ID（如 `cidSgSwV1uRJ8ByeVoQMWKEdw==`）

直接用群号发送会失败，必须使用正确的 openConversationId。

## 识别 openConversationId

### 方法：从 Gateway 日志抓取

当用户在群里 @ 机器人发消息时，gateway 日志会打印真实的 conversationId。

**步骤：**

1. 让用户在目标群里 @ 机器人发一条消息
2. 立即查看 gateway 日志：

```bash
journalctl _PID=<gateway-pid> --since "2 minutes ago" --no-pager | grep "conversationId"
```

3. 找到类似这样的日志：

```
[dingtalk-connector] [DingTalk][AICard] conversationType=2, conversationId=cidSgSwV1uRJ8ByeVoQMWKEdw==, senderStaffId=xxxxx
```

4. 提取 `conversationId` 的值（`cidSgSwV1uRJ8ByeVoQMWKEdw==`）

### 查找 Gateway PID

```bash
ps aux | grep -E "clawdbot-gateway|openclaw" | grep -v grep
```

第二列就是 PID。

## 发送群消息

使用 `message` 工具发送：

```
message(
  action="send",
  channel="dingtalk-connector",
  target="group:<openConversationId>",
  message="你的消息内容"
)
```

**示例：**

```
message(
  action="send",
  channel="dingtalk-connector",
  target="group:cidSgSwV1uRJ8ByeVoQMWKEdw==",
  message="当前时间：2026-03-12 20:30"
)
```

## 私聊发送（对比）

私聊直接用 staffId：

```
message(
  action="send",
  channel="dingtalk-connector",
  target="35141001181723839561",
  message="私聊消息"
)
```

## 常见错误

### ❌ 错误方式 1：直接用群号

```
target="154405026525"  # 失败
target="group:154405026525"  # 失败
```

### ❌ 错误方式 2：用 sessions_send

```
sessions_send(
  sessionKey="agent:main:dingtalk-connector:group:154405026525",
  message="测试"
)
```

这会把消息发给群 session 的 AI，AI 会处理并回复，但回复不会真正发到钉钉群里。

### ✅ 正确方式

```
message(
  action="send",
  channel="dingtalk-connector",
  target="group:cidSgSwV1uRJ8ByeVoQMWKEdw==",
  message="测试"
)
```

## 记录到 USER.md

识别到 openConversationId 后，建议记录到 `USER.md`：

```markdown
## 钉钉群组
- **快乐小分队**
  - 群号: `154405026525`
  - openConversationId: `cidSgSwV1uRJ8ByeVoQMWKEdw==`
  - 成员：小钦、小玉

## 钉钉通信方式
- **私聊小钦**：`message` 工具，`channel=dingtalk-connector`，`target=35141001181723839561`
- **快乐小分队群**：`message` 工具，`channel=dingtalk-connector`，`target=group:cidSgSwV1uRJ8ByeVoQMWKEdw==`
```

## 技术细节

### conversationType 含义

- `conversationType=1`：私聊
- `conversationType=2`：群聊

### 为什么群号不等于 openConversationId

钉钉内部使用两套 ID 系统：
- **群号**：面向用户的数字标识
- **openConversationId**：API 层面的加密会话 ID（Base64 编码）

连接器在收到群消息时，会用 `data.conversationId`（即 openConversationId）构建 session key，但这个值和用户看到的群号不同。

## 实战案例

**场景**：需要给"快乐小分队"群发送消息

1. 用户在群里 @ 机器人说"测试"
2. 查看日志：
   ```bash
   journalctl _PID=25673 --since "2 minutes ago" | grep conversationId
   ```
3. 找到：`conversationId=cidSgSwV1uRJ8ByeVoQMWKEdw==`
4. 发送消息：
   ```
   message(
     action="send",
     channel="dingtalk-connector",
     target="group:cidSgSwV1uRJ8ByeVoQMWKEdw==",
     message="测试成功"
   )
   ```
5. ✅ 群里收到消息
