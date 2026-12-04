# STARDesign

STARDesign 是一个 Swift Package，也提供 iOS 示例工程。示例 App 用目录展示 STARUI，点开任一入口进入可以独立操作的详情页。

## 完成标准

- 仓库根目录提供 `Package.swift`，提供 STARCore、STARUI、STAREvents、STARNetworking、STARPayments。
- 示例 App 调用本地 STARUI 产品，目录覆盖其公开 UI 组件及视觉修饰器。
- 修改用 Xcode MCP 构建，交接记录实际完成的检查和待验证范围。

## 在其他项目中使用

从 Xcode 的 **File → Add Package Dependencies…** 添加 `https://github.com/qianga3/STARDesign.git`，选择 **Exact Version**，填 `0.0.1`，然后把所需产品加入 App target。仓库为私有仓库，拉取时需要有访问权限的 GitHub 账号。

Package 的最低部署版本为 iOS 18，清单使用 Swift tools 6.2。使用组件时选择 `STARUI`，在 Swift 文件中写 `import STARUI`。

添加时按需勾选产品，每个 App target 可以选择不同组合。

| 产品 | 用途 |
| --- | --- |
| `STARCore` | 日志、网络状态及通用扩展 |
| `STARUI` | SwiftUI 组件和视觉修饰器 |
| `STAREvents` | 事件记录和分析平台适配 |
| `STARNetworking` | HTTP 请求、错误和插件接口 |
| `STARPayments` | 内购和订阅接口 |

`STARUI` 会自动链接 `STARCore`，`STARPayments` 会自动链接 `STAREvents`。需要直接使用某个模块的 API 时，在对应源文件中导入该模块。

在另一个 Swift Package 的清单中可以这样固定版本：

```swift
dependencies: [
    .package(url: "https://github.com/qianga3/STARDesign.git", exact: "0.0.1")
]
```

再把 `.product(name: "STARUI", package: "STARDesign")` 加入对应 target 的依赖。

## 工作入口

- [当前交接](docs/HANDOFF.md)
- [资料索引](docs/INDEX.md)
