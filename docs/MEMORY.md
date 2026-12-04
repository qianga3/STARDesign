# 项目记忆

## 用同仓库 Package 集成组件库

- 适用范围：新增 Swift Package 产品、调整路径或在示例 App 开发组件。
- 仓库根目录的 [Package.swift](../Package.swift) 定义 STARDesign，产品源码在 `Sources/`。示例 Xcode 工程通过相对路径 `.` 引用这个本地 Package，源码改动可直接在示例 App 验证。
- 保留 STARCore、STARUI、STAREvents、STARNetworking、STARPayments 五个原产品名。示例 App 的组件目录只展示 STARUI 的 UI，通过公开 API 接入。
