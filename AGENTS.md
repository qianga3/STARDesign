# STARDesign 项目规则

## 会话接续

- 新会话先读 `PROJECT.md` 和 `docs/HANDOFF.md`。用 `docs/INDEX.md` 定位资料，需要复用项目决定时查 `docs/MEMORY.md`。
- 收尾更新交接，区分已完成、实际验证、待验证和下一步。交接不超过 4 KiB，项目记忆不超过 25 KiB。
- 自查本批改动并修复确认的问题。Review 无问题时提示「review完成，没有问题」。全部回复用中文。

## iOS 实现与验证

- Xcode 项目只用 Xcode MCP 构建。构建工具不可用时告知用户。
- SwiftUI 图片使用真实图片资源。禁止系统图标、代码绘图替代图片、占位图文件和生图。向 `Assets.xcassets` 加资源时使用 Folder with Namespace。新增图片路径的批次先请用户补图，补齐后再编译。含视频的 View 只核对视频路径存在。
- 新建 UI 前先查现有组件并优先复用。示例页通过本地 Swift Package 调用组件，保留组件及产品的原名。
