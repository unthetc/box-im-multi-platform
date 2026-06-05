# box-im-multi-platform（MIT）

> 多端原生 IM：对齐 `@im-uniapp` 全量能力，对接 [bluexsx/box-im](https://github.com/bluexsx/box-im) 后端；强调原生性能与系统级体验（CallKit、浮窗、PIP、蓝牙路由、离线 AI 等）。

**生产应用「找事」**（iOS / Android / 鸿蒙）已上线应用商店。

## 应用商店

| 平台                 | 下载                                                                  |
| -------------------- | --------------------------------------------------------------------- |
| **App Store（iOS）** | [找事](https://apps.apple.com/cn/app/%E6%89%BE%E4%BA%8B/id1619284612) |
| **华为应用市场**     | [找事](https://url.cloud.huawei.com/AI61su9Lgc)                       |

测试环境可联系作者。

## 近期更新

- **商店上线**：iOS App Store、华为应用市场正式版
- **音视频来电**：系统来电 UI；Android `CallStyle` + 全屏 Intent；蓝牙/听筒/扬声器路由切换
- **红包与钱包**：聊天发红包/抢红包（拼手气/普通）、WS 实时状态同步；零钱充值/提现，**微信 + 支付宝**
- **位置消息**：地图选点、附近 POI、消息内预览；
- **社区圈子**：Feed、话题、付费/免费圈、游客首屏；IM 扩展卡（红包/位置/分享）
- **登录**：号码认证一键登录
- **离线 AI**：Sherpa 语音转写；OCR + 离线翻译（纯离线无需联网付费）
- **体验**：社区骨架屏 shimmer、深浅色、混排媒体预览、国际化

## 能力概览

相对 UniApp，原生端优先落地：

- **性能**：Room/WCDB 行式落库；Compose/SwiftUI/AskUI，纯原生开发
- **业务扩展**：红包 IM 卡、位置卡、分享卡；钱包与微信/支付宝支付
- **系统级**：浮窗、PIP、相册选择器、草稿、推送
- **AI**：离线 ASR；OCR「提取并翻译」；端侧翻译引擎
- **i18n**：iOS / Android 已完成；鸿蒙 / RN / Flutter 进行中

对齐原则：以 `@im-uniapp` 为行为基准，同场景同结果验收；平台差异在 issue/文档标注。

## 支持进度表

> `✅` 已完成 · `🚧` 进行中 · `⬜` 未开始

| 功能模块                               | iOS | Android | HarmonyOS | 备注                                |
| -------------------------------------- | --- | ------- | --------- | ----------------------------------- |
| IM 核心（登录/会话/好友/群/消息/同步） | ✅  | ✅      | ✅        |                                     |
| 媒体消息（图/语音/文件）               | ✅  | ✅      | ✅        | multipart 与缓存持续对齐            |
| 音视频通话 + 路由                      | ✅  | ✅      | ✅        |                                     |
| 推送（个推，非 Firebase）              | ✅  | ✅      | ✅        | 鸿蒙已切 `@getui/push`              |
| 系统浮窗 / PIP                         | ✅  | ✅      | ✅        | 鸿蒙：应用内条 ✅，系统级浮窗与 PIP |
| 红包（发/抢/WS 同步）                  | ✅  | ✅      | ✅        | 三端 SendSheet + 气泡卡；           |
| 位置消息（选点/POI/预览）              | ✅  | ✅      | ✅        |                                     |
| 钱包 / 微信·支付宝支付                 | ✅  | ✅      | 🚧        |                                     |
| 社区 / 圈子                            | ✅  | ✅      | ✅        | Feed 骨架屏 shimmer；付费圈         |
| 一键登录                               | ✅  | ✅      | ✅        |                                     |
| 离线 ASR / OCR / 翻译                  | ✅  | ✅      | ✅        | 三端 ASR                            |
| i18n                                   | ✅  | ✅      | ✅        |                                     |

React Native：IM 核心 ✅，媒体/浮窗/PIP 等 🚧。Flutter：规划中。

## 许可

- ✅ 可免费学习研究
- ⚠️ 传播/商业使用需作者书面许可
- 🚫 严禁违法用途

## 截图

### iOS

| | | | | |
| - | - | - | - | - |
| ![iOS 1](./images/ios/IMG_0102.jpg) | ![iOS 2](./images/ios/IMG_0103.jpg) | ![iOS 3](./images/ios/IMG_0104.jpg) | ![iOS 4](./images/ios/IMG_0105.jpg) | ![iOS 5](./images/ios/IMG_0106.jpg) |
| ![iOS 6](./images/ios/IMG_0107.jpg) | ![iOS 7](./images/ios/IMG_0108.jpg) | ![iOS 8](./images/ios/IMG_0109.jpg) | ![iOS 9](./images/ios/IMG_0110.jpg) | ![iOS 10](./images/ios/IMG_0111.jpg) |

### Android

| | | | | |
| - | - | - | - | - |
| ![Android 1](./images/android/1.jpg) | ![Android 2](./images/android/2.jpg) | ![Android 3](./images/android/3.jpg) | ![Android 4](./images/android/4.jpg) | ![Android 5](./images/android/5.jpg) |
| ![Android 6](./images/android/6.jpg) | ![Android 7](./images/android/7.jpg) | ![Android 8](./images/android/8.jpg) | <img src="./images/android/9.gif" width="180" alt="Android 浮窗演示" /> | |

## 技术支持

使用问题、商务合作或定制开发，请微信扫码联系：

<p align="center">
  <img src="./images/image.png" width="240" alt="微信技术支持二维码" />
</p>
