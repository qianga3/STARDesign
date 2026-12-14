# STARDesign

STARDesign 是面向 iOS 的 Swift Package，包含基础工具、SwiftUI 组件、事件上报、网络请求和应用内购买。支持 iOS 18 及以上，使用 Swift 6.2 工具链。

## 模块

| 模块 | 功能 |
| --- | --- |
| [STARCore](Sources/STARCore) | 日志、网络状态监控、任务状态，以及 Bundle、Date 和 String 常用扩展。 |
| [STARUI](Sources/STARUI) | SwiftUI 组件和修饰器，包括进度条、选择器、刻度尺、轮播、导航栏、弹窗、轻提示、多选行和循环视频。 |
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

## LoopingVideoPlayer

`LoopingVideoPlayer(url:)` 是 STARUI 的本地视频组件。视频静音循环，按容器等比铺满并裁剪。离开页面或进入后台时暂停，系统开启「减少动态效果」时停在首帧。 [播放器源码](Sources/STARUI/UI/LoopingVideoPlayer.swift)

接入时把本地视频加入 App target，再将资源 URL 传给组件。

```swift
import STARUI
import SwiftUI

struct LocalVideoExample: View {
    var body: some View {
        if let url = Bundle.main.url(forResource: "myVideo", withExtension: "mp4") {
            LoopingVideoPlayer(url: url)
                .frame(width: 100, height: 100)
        }
    }
}
```

## 示例项目

打开 [STARDesign.xcodeproj](STARDesign.xcodeproj) 并运行 `STARDesign`。首页列出组件，点击条目进入独立详情页体验交互。

### LinkedPagingView 共享 Header

从 **STARUI → 交互示例 → LinkedPagingView** 进入。两页共用一个 Header，在文案右侧使用 `LoopingVideoPlayer` 播放 STAR207 首页的 `homeCreate.mp4`。 [Header 示例](STARDesign/LinkedPagingDemoView.swift) · [示例视频](STARDesign/Resources/homeCreate.mp4) · [播放器接入](#loopingvideoplayer)

#### 下拉刷新与分页加载

在当前 `main` 的示例中，用右上角 **Options** 切换刷新模式和 **Load More**。

- **Shared Refresh** 从共享 Header 上方显示加载动画，一次刷新两页。
- **Independent Refresh** 只刷新当前列表，Header 和分类栏保持原位。
- 开启 **Load More** 后，列表下方剩余少于 7 条时预取。每次模拟加载 0.15 秒并追加 20 条，每个列表最多 60 条。

下拉超过阈值后松手，`loadingSmall` 会停留在加载位置，刷新结束后平滑收回。接入自定义数据时，通过 `LinkedPagingView` 的 `refresh` 参数传入 `.shared { ... }` 或 `.independent { page in ... }`。列表内容闭包的第二个参数标记当前页是否可触发预取，由调用方实现分页。 [容器源码](Sources/STARUI/UI/LinkedPagingView.swift) · [预取示例](STARDesign/LinkedPagingDemoView.swift) · [加载动画组件](Sources/STARUI/UI/SmallLoadingView.swift)

### TripDetail

从 **STARUI → 交互示例 → TripDetail** 进入 10 天模拟行程。点日期可跳到对应分组，滚动列表会更新当前日期。浏览卡片用大色块，编辑卡片用同色缩略块。

点 **Edit** 或长按卡片进入编辑。按住卡片可在当天或跨天拖动排序，点 **Done** 返回浏览并保留新顺序。两种状态都支持左滑预览两项、三项或四项操作。列表只在切换版式时交接位置。 [示例源码](STARDesign/TripDetail/TripDetailDemo.swift) · [交互说明与验收记录](docs/TripDetail-STAR207.md)

### CustomNavigationBar

在当前 `main` 分支运行示例 App，从 **STARUI → 导航与弹层 → CustomNavigationBar** 进入。用底部的 **Gradient**、**Clear** 和 **Frosted** 在同一滚动位置比较三种背景。示例的渐变档与滚动区共用系统底色，底缘渐隐。通透和磨砂在列表顶部共用页面背景，滚动后逐步显现系统模糊。

使用 `CustomNavigationBarConfig(backgroundStyle: .frosted)` 选择磨砂，也可以选用 `.clear` 或默认的 `.gradient`。渐变颜色由 `backgroundColors` 配置。 [组件源码](Sources/STARUI/UI/CustomNavigationBar.swift) · [示例代码](STARDesign/PresentationDemos.swift)

### Bottom Alert Window

在当前 `main` 分支运行示例 App，从 **STARUI → 导航与弹层 → Bottom Alert Window** 进入。**Window** 使用当前场景的独立窗口，**Overlay** 在挂载的 SwiftUI 容器内显示。

- 点 **Show Short Content** 试自适应高度。在 Window 模式下，面板先在屏幕外完成布局，再与遮罩和页面模糊一起入场。
- 点「打开第一层」体验 520、420、220 pt 三层弹窗。在第三层输入后点「关闭 B」，第一层和第三层保留，第三层的输入及键盘继续可用。第二层退场后，Demo 依次显示该层的退场回调和本次关闭的完成回调。
- 「下拉收起」和「点击空白收起」会应用于新打开的示例层。下拉可从把手发起，也可在列表滚到顶部后继续下拉。用 **Positions and Transitions** 分别选择停靠位置、入场和退场方向，点 **Show Popup** 预览。

在当前 `main` 接入时，创建 `BottomAlertPresenter(displayMode:)`，在宿主视图加 `.bottomAlert(presenter:)`，调用 `show` 或 `present`。省略 `BottomAlertPanel` 的 `height` 会按内容布局，传入 `height` 可指定固定高度。

每层可分别设置 `dismissOnDrag` 和 `dismissOnBackgroundTap`，默认都开启。保存成功展示时返回的 ID，用 `dismiss(id:completion:)` 关闭指定层。退场后先调用展示时传入的 `onDismiss`，再调用本次关闭的 `completion`。用 `dismissAll(completion:)` 关闭全部后接收完成回调。

传入 `backgroundBlurRadius: 2.5` 可启用示例中的背景模糊，默认值为 `0`。模糊作用于挂载 `.bottomAlert(presenter:)` 的宿主视图，Window 和 Overlay 都适用。最后一层关闭后，背景恢复清晰。[组件源码](Sources/STARUI/UI/BottomAlert/BottomAlertWindow.swift) · [面板源码](Sources/STARUI/UI/BottomAlert/BottomAlertPanel.swift) · [示例代码](STARDesign/BottomAlertDemosView.swift)

### ToastBannerView

在当前 `main` 分支运行示例 App，从 **STARUI → 导航与弹层 → ToastBannerView** 进入。选择 **Drop + fade** 或 **Fade**，再连续点击 **Simulate browsing update** 和 **Simulate editing update**。新提示触发时，旧提示立即隐藏，新提示从头播放所选动画并重新计时。连续触发相同内容也会重播。编辑提示可以点击 **View update**，关闭提示并更新计数。

在 SwiftUI 页面顶部叠加 `ToastBannerView(modal:)`，用同一个 `ToastModal` 调用 `presentBanner`。可以指定显示时长、入场动画和操作按钮。 [示例代码](STARDesign/PresentationDemos.swift)

### OB Multi-Select

在当前分支运行示例 App，从 **STARUI → 控件 → OB Multi-Select** 进入。可以多选或取消，滚动时底部按钮保持固定。选中至少一项后，点击 **Continue** 查看已选内容。

- [OnboardingOptionRow](Sources/STARUI/UI/OnboardingOptionRow.swift) 由调用方传入图标和选中状态，提供胶囊布局、勾选动画与选择触觉反馈。
- [BottomActionGradient](Sources/STARUI/UI/BottomActionGradient.swift) 在固定按钮背后淡出滚动内容，并用实色覆盖底部安全区。
