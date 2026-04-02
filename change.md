# 消息撤回功能变更记录

## 功能概述
为聊天室添加消息撤回功能，用户可以在消息发送后 2 分钟内撤回自己的消息。

---

## 修改的文件

### 1. 数据库模型
**文件**: `models/message.go`

**修改内容**:
- 在 `Message` 结构体中添加 `IsRevoked` 字段（布尔类型，默认 false）
- 添加 `RevokeMessage(msgId uint, userId int)` 函数，用于撤回消息：
  - 验证消息是否存在
  - 验证是否为消息发送者
  - 验证是否已撤回
  - 验证是否在 2 分钟内
  - 更新消息状态：设置 IsRevoked=true，Content="消息已撤回"，清空图片

---

### 2. WebSocket 服务
**文件**: `ws/go_ws/serve.go`

**修改内容**:
- 新增消息类型常量 `msgTypeRevoke = 6`
- 在 `msgData` 结构体中添加 `MsgId` 字段
- 修改 `formatServeMsgStr()` 函数：
  - 处理 msgTypeSend 类型时，返回消息的 ID
  - 处理 msgTypeRevoke 类型时，验证撤回逻辑并返回撤回结果
- 修改 `notify()` 函数，添加 `includeSelf` 参数来控制是否向发送者自己发送消息
- 修改消息处理 switch 语句：
  - msgTypeSend 时设置 includeSelf=true，确保发送者自己也能收到消息
  - msgTypeRevoke 时设置 includeSelf=true，确保撤回者自己也能看到更新

---

### 3. HTML 模板
**文件**: `views/room.html`

**修改内容**:
- 在历史消息渲染中，为自己的消息添加 `data-msg-id` 和 `data-created-at` 属性
- 添加撤回按钮（初始隐藏）
- 更新 Public.js 引用的版本号，确保不缓存

---

### 4. 前端 JavaScript
**文件**: `static/javascripts/Public.js`

**修改内容**:
- 添加 `handleRevokeMessage(msgId)` 函数：处理撤回通知，更新界面
- 添加 `revokeMessage(msgId)` 函数：发送撤回请求到服务器
- 添加 `checkRevokeButtons()` 函数：定期检查并显示/隐藏撤回按钮
- 添加鼠标悬停事件 `mouseenter`：显示撤回按钮（2分钟内）
- 添加鼠标离开事件 `mouseleave`：隐藏撤回按钮
- 添加点击撤回按钮事件：确认后发送撤回请求
- 修改收到消息（status=3）的处理：自己的消息正常显示并带撤回按钮
- 修改发送消息逻辑：等服务器返回后再显示消息（确保有正确的 msg_id）

---

### 5. 数据库迁移脚本
**文件**: `sql/migration_add_revoke_column.sql`

**内容**:
```sql
-- 为消息表添加撤回字段
ALTER TABLE `messages` ADD COLUMN `is_revoked` TINYINT(1) NOT NULL DEFAULT 0;
```

---

## 使用说明

### 1. 数据库迁移
首先执行数据库迁移脚本添加 `is_revoked` 字段：
```sql
USE go_gin_chat;
ALTER TABLE messages ADD COLUMN is_revoked TINYINT(1) NOT NULL DEFAULT 0;
```

### 2. 撤回消息操作
1. 将鼠标悬停在**自己发送的消息**上
2. 在**2分钟内**会显示"撤回"按钮
3. 点击"撤回"并确认
4. 消息会更新为"消息已撤回"

### 3. 验证规则
- 只能撤回**自己**发送的消息
- 只能在发送后**2分钟内**撤回
- 已撤回的消息**不能再次撤回**
- 超时或无权撤回会显示错误提示

---

## 技术细节

### 消息流程
1. **发送消息**: 后端保存消息后，通过 WebSocket 广播给房间内所有用户（包括发送者）
2. **撤回请求**: 前端发送撤回请求，包含 msg_id、uid、room_id
3. **撤回验证**: 后端验证权限和超时时间
4. **撤回成功**: 更新数据库，广播撤回通知给房间内所有用户
5. **撤回显示**: 前端收到撤回通知，更新对应消息显示为"消息已撤回"

### 前端时间检查
- 新消息使用时间戳（毫秒）
- 历史消息使用时间字符串（如 "2026-04-02 17:00:00"）
- 自动检测并计算时间差，超过2分钟则不显示撤回按钮

---

## 兼容性
- ✅ Firefox 浏览器
- ✅ Chrome 浏览器
- ✅ Edge 浏览器
