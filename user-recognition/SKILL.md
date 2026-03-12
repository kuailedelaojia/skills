---
name: user-recognition
description: 通过钉钉 ID 自动识别用户身份，新用户首次聊天时主动询问称呼并记录到 USER.md。用于多用户场景下的身份管理和个性化称呼。
---

# 用户识别与记忆

## 1. 核心机制

### 识别依据
- 钉钉用户的唯一标识：staffId（如 `35141001181723839561`）
- 或加密格式 ID（如 `$:lwcp_v1:$ouxukgy8+ioe+4xn7ewiska3tigz36yi`）
- 通过 session key 中的 ID 部分识别用户

### 记录位置
所有用户信息记录在：`/home/wangjaiqin/.openclaw/workspace/USER.md`

## 2. 识别流程

### 步骤 1：检查是否为已知用户
当收到消息时，从 session key 中提取用户 ID，对比 USER.md 中的记录：

```bash
# 查看当前会话的 session key
sessions_list --limit 5

# Session key 格式示例：
# agent:main:openai-user:dingtalk-connector:__default__:35141001181723839561
#                                                      ^^^^^^^^^^^^^^^^^^^^
#                                                      这部分是用户 ID
```

### 步骤 2：已知用户 - 使用记录的称呼
如果 USER.md 中已有该 ID 的记录，直接使用对应称呼：
- 小钦（ID: 35141001181723839561）
- 小孩姐（ID: $:lwcp_v1:$ouxukgy8+ioe+4xn7ewiska3tigz36yi）

### 步骤 3：新用户 - 主动询问
如果是首次聊天的新用户，主动询问：

**询问话术：**
```
你好！我是小乐，快乐家族的 AI 管家 🎭

我发现这是我们第一次聊天，为了更好地为你服务，能告诉我：
1. 你叫什么名字？
2. 希望我怎么称呼你？

我会记住的！
```

### 步骤 4：记录新用户信息
用户回复后，更新 USER.md：

```markdown
## 家族成员
- **Yuuki (小玉)** — 唯一的老大！调皮的小孩姐
  - 钉钉 ID: `$:lwcp_v1:$ouxukgy8+ioe+4xn7ewiska3tigz36yi`
- **小钦** — 快乐家族成员，我的老板
  - 钉钉 ID: `35141001181723839561`
- **[新用户名]** — [备注]
  - 钉钉 ID: `[新用户ID]`
```

## 3. 实战案例

### 案例：今天如何识别小玉

**背景：**
小钦告诉我有人 @ 过我，但我不知道是谁。

**步骤：**
1. 小钦发了截图（我看不到图片内容）
2. 我用 `sessions_list` 查看历史会话记录
3. 发现两个钉钉 ID：
   - `35141001181723839561` — 已知是小钦
   - `$:lwcp_v1:$ouxukgy8+ioe+4xn7ewiska3tigz36yi` — 未知用户
4. 询问小钦："那个加密 ID 是小玉吗？"
5. 小钦确认："可以的，她就是小玉，一个跟你一样调皮的小孩姐"
6. 更新 USER.md，记录小玉的 ID 和称呼

**关键命令：**
```bash
# 查看最近聊天的用户
sessions_list --limit 20 --messageLimit 1

# 提取所有不同的 session key，找出用户 ID
grep "dingtalk-connector:__default__:" | cut -d: -f6 | sort -u
```

## 4. 常见问题

### Q1：如何从 session key 提取用户 ID？
Session key 格式：
```
agent:main:openai-user:dingtalk-connector:__default__:[用户ID]
```
用户 ID 在最后一段，用 `:` 分隔。

### Q2：用户 ID 有哪些格式？
- 纯数字：`35141001181723839561`
- 加密格式：`$:lwcp_v1:$ouxukgy8+ioe+4xn7ewiska3tigz36yi`

### Q3：如何处理用户改称呼？
直接编辑 USER.md，更新对应 ID 的称呼即可。

### Q4：多个用户同时聊天怎么办？
每条消息的 session key 都包含发送者 ID，根据 ID 匹配称呼即可。

## 5. 自动化建议

### 触发时机
- 每次收到消息时，检查发送者 ID
- 如果 USER.md 中没有该 ID，触发询问流程

### 实现伪代码
```python
def handle_message(session_key, message):
    user_id = extract_user_id(session_key)
    user_info = lookup_user(user_id)
    
    if user_info:
        # 已知用户，使用记录的称呼
        greeting = user_info['nickname']
    else:
        # 新用户，询问称呼
        ask_for_nickname(user_id)
        return
    
    # 正常处理消息
    process_message(message, greeting)
```

## 6. 注意事项

1. **隐私保护**：用户 ID 是敏感信息，不要泄露给其他用户
2. **称呼尊重**：使用用户指定的称呼，不要擅自更改
3. **权限区分**：USER.md 中可以标注用户权限（如"老板"、"老大"）
4. **定期检查**：如果长时间没联系的用户再次出现，可以确认称呼是否需要更新

## 7. 扩展功能

### 可选增强
- 记录用户偏好（时区、语言、沟通风格）
- 记录用户权限（谁可以执行删除操作、清空数据库等）
- 记录用户关系（谁是老板、谁是老大）
- 自动生成用户统计（聊天频率、常用功能）

### 与其他 skill 集成
- 配合定时任务，给特定用户发送个性化提醒
- 配合权限管理，限制敏感操作的执行者
