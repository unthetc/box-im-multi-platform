# Framework-Swift — 底层逻辑 + 公共 UI 小组件

本目录为 **framework** 下的 Swift 层，包含：

1. **底层业务逻辑**：Core（Common、Data、Database、DI）、各 Feature 的 Data/Domain（Repository、ViewModel 等），**不包含完整页面**。
2. **公共 UI 小组件**：`Core/UI/` 下放置可复用的小组件（头像、成员列表选择、会话 item、搜索栏、连接状态条等），供 app 拼完整页面时引用。

## 目录结构

```
framework/framework-swift/
├── Core/
│   ├── Common/      # 常量、状态、工具、Push、Cache 等
│   ├── Data/        # Network、WebSocket、Upload
│   ├── Database/    # DAO、Entity、MessageCacheManager
│   ├── DI/          # 依赖注入
│   └── UI/          # 公共 UI 小组件：头像、成员选择、会话 item 等（见 Core/UI/README.md）
└── Feature/
    ├── Auth/        # Data、Domain（无 Presentation）
    ├── Chat/        # Data、Domain
    ├── Friend/      # Data、Domain
    ├── Group/       # Data、Domain
    ├── Profile/      # Domain
    └── RTC/         # Data
```

- **共享常量**：`Core/Common/Constants/` 下提供 BoxImStrings、BoxImIcons、BoxImColors、Config、MessageType 等，app 直接引用。
