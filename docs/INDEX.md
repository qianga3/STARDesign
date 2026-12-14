# 项目资料索引

- [项目说明](../PROJECT.md) · 项目目标和完成标准。
- [项目规则](../AGENTS.md) · 会话接续与 iOS 验证约定。
- [当前交接](HANDOFF.md) · 进度、验证和下一步。
- [项目记忆](MEMORY.md) · 长期有效的项目决定。
- [Package.swift](../Package.swift) · Swift Package 的产品、依赖和目标。
- [STARUI 源码](../Sources/STARUI) · 组件与修饰器。

## 视频播放

- [LoopingVideoPlayer](../Sources/STARUI/UI/LoopingVideoPlayer.swift) · STARUI 的本地循环视频组件。 [接入说明](../README.md#loopingvideoplayer)

## 下拉刷新与分页加载

- [LinkedPagingView](../Sources/STARUI/UI/LinkedPagingView.swift) · 共用或独立下拉刷新，向当前列表提供预取状态。 [接入与示例](../README.md#下拉刷新与分页加载)
- [SmallLoadingView](../Sources/STARUI/UI/SmallLoadingView.swift) · 刷新与分页共用的 Lottie 加载组件。 [loadingSmall 动画](../Sources/STARUI/Resources/Animations/loadingSmall.json)

## 示例

- [示例 App 入口](../STARDesign/STARDesignApp.swift) · SwiftUI 入口。
- [组件目录](../STARDesign/ContentView.swift) · 列表与详情路由。
- [LinkedPagingView 共享 Header](../STARDesign/LinkedPagingDemoView.swift) · 视频播放组件在 Header 中的用法。 [示例视频](../STARDesign/Resources/homeCreate.mp4)
- [TripDetail 交互对照与验收](TripDetail-STAR207.md) · 日期、卡片、贯穿式左滑和编辑排序。 [示例源码](../STARDesign/TripDetail/TripDetailDemo.swift)
