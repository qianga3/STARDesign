# STARDesign

STARDesign 是面向 iOS 的 Swift Package，包含基础工具、SwiftUI 组件、事件上报、网络请求和应用内购买。支持 iOS 18 及以上，使用 Swift 6.2 工具链。

## 模块

| 模块 | 功能 |
| --- | --- |
| [STARCore](Sources/STARCore) | 日志、网络状态监控、任务状态，以及 Bundle、Date 和 String 常用扩展。 |
| [STARUI](Sources/STARUI) | SwiftUI 组件和修饰器，包括进度条、选择器、刻度尺、轮播、弹窗、轻提示和多选行。 |
| [STAREvents](Sources/STAREvents) | 统一上报事件和用户属性，支持 AppsFlyer 和 Mixpanel。 |
| [STARNetworking](Sources/STARNetworking) | 基于 URLSession 的 HTTP 请求，提供参数编码、插件接口和 SSE 事件流。 |
| [STARPayments](Sources/STARPayments) | 基于 RevenueCat 的应用内购买和订阅，支持查询商品、购买和恢复购买。 |

## 添加 Package

[Package 仓库](https://github.com/qianga3/STARDesign.git) · [版本 0.0.1](https://github.com/qianga3/STARDesign/releases/tag/0.0.1)

在 Xcode 中打开 **File → Add Package Dependencies…**，粘贴以下地址，选择 **Exact Version** 并填写 `0.0.1`。在产品列表中按需将模块添加到目标，例如选择 `STARUI` 后在 Swift 文件中使用 `import STARUI`。

```text
https://github.com/qianga3/STARDesign.git
```

仓库为私有仓库，接入时需要使用具备读取权限的 GitHub 账号。

## 示例项目

打开 [STARDesign.xcodeproj](STARDesign.xcodeproj) 并运行 `STARDesign`。首页列出组件，点击条目进入独立详情页体验交互。

### OB Multi-Select

在当前分支运行示例 App，从 **STARUI → 控件 → OB Multi-Select** 进入。可以多选或取消，滚动时底部按钮保持固定。选中至少一项后，点击 **Continue** 查看已选内容。

- [OnboardingOptionRow](Sources/STARUI/UI/OnboardingOptionRow.swift) 由调用方传入图标和选中状态，提供胶囊布局、勾选动画与选择触觉反馈。
- [BottomActionGradient](Sources/STARUI/UI/BottomActionGradient.swift) 在固定按钮背后淡出滚动内容，并用实色覆盖底部安全区。
