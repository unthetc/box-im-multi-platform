# framework-kotlin — 逻辑与共享 UI 层

本目录为 **framework** 下的 **Kotlin 层**：**core**（common、network、database、domain、theme、ui）与 **feature** 的 data/domain。供 **app-android-kotlin** 等引用。

---

## 目录结构

```
framework-kotlin/
├── core/
│   ├── common/     # 全局状态、Token、常量、工具、DI
│   ├── network/    # HTTP/WS、API（BoxImApi.kt）、DTO（model/*）、上传、WebSocket
│   ├── database/   # Room、Entity、DAO、缓存
│   ├── domain/     # 领域模型、Repository 接口
│   ├── theme/      # 设计规范：颜色/尺寸/图标/Typography（包名 com.boxim.core.ui）
│   └── ui/         # 共享 Composable：BoxImTheme、Avatar、SearchBar 等（依赖 theme + common）
│   └── service/    # 保活：KeepAliveService、KeepAliveManager、ReconnectWorker（接口由 app 实现）
├── feature/        # 功能模块（data/domain + di，无 presentation）
│   ├── auth/
│   ├── chat/
│   ├── friend/
│   ├── group/
│   ├── profile/
│   └── rtc/
└── docs/           # 规范与清单（见下方「文档」）
```

- **API 与 DTO**：统一在 **core/network**（`api/BoxImApi.kt` + `model/*/XxxDtos.kt`），feature 仅做 Repository 实现与 DTO→Entity/Domain 映射。
- **theme 与 ui**：包名均为 `com.boxim.core.ui`，通过模块名区分；详见 **core/README.md**。
---

## 构建

```bash
cd framework/framework-kotlin
./gradlew assembleDebug
```

建议使用 **JDK 17**。
