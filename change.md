# Go-Gin-Chat 项目修改记录

## 一、数据库配置修改

### 修改文件：`conf/config.go.env`

**修改内容：**
- 数据库地址：`127.0.0.1` → `192.168.237.242`
- 用户名：`admin` → `root`
- 密码：`admin` → `Aa@123456`
- 库名：`go_gin_chat`（保持不变）

```go
// 修改前
"dsn": "admin:admin@tcp(127.0.0.1:3306)/go_gin_chat?charset=utf8mb4&parseTime=True&loc=Local"

// 修改后
"dsn": "root:Aa@123456@tcp(192.168.237.242:3306)/go_gin_chat?charset=utf8mb4&parseTime=True&loc=Local"
```

---

## 二、消息撤回功能实现

### 1. 数据库模型修改

#### 修改文件：`models/message.go`

**新增字段：**
```go
type Message struct {
    gorm.Model
    ID         uint
    UserId     int
    ToUserId   int
    RoomId     int
    Content    string
    ImageUrl   string
    IsRevoked  int       `gorm:"default:0"` // 0: 未撤回, 1: 已撤回  ← 新增字段
    CreatedAt  time.Time
    UpdatedAt  time.Time
}
```

**新增方法：**
- `RevokeMessage(msgId uint, userId int) (bool, string)` - 撤回消息，包含2分钟时间限制检查
- `GetMessageById(msgId uint) (Message, error)` - 根据ID获取消息

### 2. 数据库连接优化

#### 修改文件：`models/mysql.go`

**新增功能：**
- 添加数据库连接错误处理
- 添加自动迁移功能（AutoMigrate），自动创建 `is_revoked` 字段

```go
// 自动迁移表结构
ChatDB.AutoMigrate(&Message{}, &User{})
```

### 3. WebSocket 服务修改

#### 修改文件：`ws/go_ws/serve.go`

**新增消息类型：**
```go
const msgTypeRevoke = 6  // 撤回消息
```

**新增数据字段：**
```go
type msgData struct {
    // ... 原有字段 ...
    MsgId      uint          `json:"msg_id"`      // 消息ID
    IsRevoked  int           `json:"is_revoked"`  // 是否已撤回
    RevokeMsg  string        `json:"revoke_msg"`  // 撤回提示信息
}
```

**新增处理逻辑：**
- 在 `read()` 函数中添加撤回消息的特殊处理
- 新增 `notifyRevoke()` 函数处理撤回消息通知
- 支持群聊和私聊消息的撤回

### 4. 前端页面修改

#### 修改文件：`views/room.html`

**新增样式：**
```css
.chat_info li.revoked {
    opacity: 0.7;
}
.chat_info li {
    position: relative;
}
.chat_info li .revoke-btn {
    font-size: 12px;
    color: #666;
    text-decoration: none;
    padding: 2px 8px;
    border: 1px solid #ccc;
    border-radius: 3px;
    background: #f0f0f0;
    margin-left: 10px;
    cursor: pointer;
}
.chat_info li .revoke-btn:hover {
    background: #e0e0e0;
    color: #333;
}
```

**消息模板修改：**
- 为每条消息添加 `data-msg-id` 和 `data-user-id` 属性
- 为已撤回消息添加 `revoked` 类
- 在消息时间后添加"撤回"按钮（仅对自己发送的未撤回消息显示）
- 已撤回消息显示"消息已撤回"提示

#### 修改文件：`static/javascripts/Public.js`

**新增功能：**
1. `updateRevokedMessage(msgId, content)` - 更新UI显示已撤回消息
2. `sendRevokeMessage(msgId, toUid)` - 发送撤回请求

**消息处理更新：**
- 收到消息时保存消息ID
- 处理撤回消息响应（status = 6）
- 新发送的消息自动添加撤回按钮

---

## 三、功能特性

### 消息撤回功能特点：

1. **时间限制**：只能在消息发送后 **2分钟内** 撤回
2. **权限控制**：只能撤回自己发送的消息
3. **状态同步**：撤回后所有在线用户实时看到更新
4. **UI反馈**：
   - 撤回按钮显示在时间后面
   - 已撤回消息显示灰色斜体的"消息已撤回"
   - 超过2分钟的消息无法撤回

### 支持场景：
- ✅ 群聊消息撤回
- ✅ 私聊消息撤回
- ✅ 图片消息撤回
- ✅ 文字消息撤回

---

## 四、项目截图

> **注意**：请将截图保存为 `项目截图.png` 放在项目根目录，即可在预览中显示。

### 1. 聊天室界面（显示撤回按钮）

![聊天室界面](./项目截图.png)

**截图说明：**
- 自己发送的消息右侧显示"撤回"按钮
- 按钮位于发送时间后面
- 鼠标悬停时按钮样式会变化

**截图步骤：**
1. 打开浏览器访问 `http://127.0.0.1:8322`
2. 登录并进入聊天室
3. 发送一条消息
4. 截图显示消息旁边的"撤回"按钮
5. 保存为 `项目截图.png`

### 2. 消息撤回后的效果

![撤回效果](./项目截图.png)

**截图说明：**
- 已撤回的消息显示"消息已撤回"
- 文字为灰色斜体样式
- 消息透明度降低（opacity: 0.7）

**截图步骤：**
1. 点击"撤回"按钮撤回消息
2. 截图显示消息变为"消息已撤回"状态
3. 保存为 `项目截图.png`（或使用不同文件名并在上面修改路径）

---

## 五、文件修改清单

| 序号 | 文件路径 | 修改类型 | 修改说明 |
|:---:|:---|:---:|:---|
| 1 | `conf/config.go.env` | 修改 | 数据库连接配置 |
| 2 | `models/message.go` | 修改 | 添加IsRevoked字段和撤回方法 |
| 3 | `models/mysql.go` | 修改 | 添加自动迁移功能 |
| 4 | `ws/go_ws/serve.go` | 修改 | 添加撤回消息类型和处理逻辑 |
| 5 | `views/room.html` | 修改 | 添加撤回按钮样式和模板逻辑 |
| 6 | `static/javascripts/Public.js` | 修改 | 添加撤回功能前端逻辑 |

---

## 六、启动方式

```bash
# 编译
go build -o go-gin-chat.exe

# 运行
.\go-gin-chat.exe
```

访问地址：**http://127.0.0.1:8322**

---

## 七、注意事项

1. 首次启动会自动迁移数据库表结构，添加 `is_revoked` 字段
2. 如果浏览器缓存导致样式不更新，请按 `Ctrl+F5` 强制刷新
3. 撤回功能仅限2分钟内发送的消息
