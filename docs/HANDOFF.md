# 当前交接 · 2026-12-07

## 当前状态

- Swift Package 名为 STARDesign。[Package.swift](../Package.swift) 位于仓库根目录，五个产品的源码在 `Sources/`。
- 示例 App 引用同仓库的本地 Package。[组件目录](../STARDesign/ContentView.swift) 以控件、导航与弹层、外观三组展示 19 个入口，每项进入独立详情。
- 项目说明、规则、交接、资料索引和记忆均可在 Xcode 项目导航查看。

## 验证

- iPhone 18 Pro Max 已验顶部 Toast 连续触发后重新入场并重新计时，支持下落和淡入、查看更新，上划无响应。效果已确认。
- CodeGraph 已同步，已检索 Toast 和 OB 的示例入口与组件。
- 模拟器确认首页可进入详情并返回。SystemAlertView 和 AlertWindowRootView 均弹出确认框，点击保存后详情显示「已保存」。ToastWindowRootView 可重复显示提示，并会自动关闭。
- 图片和视频背景详情通过「文件」选择媒体。导入验证见 iPhone Duo 验证记录。

## CustomPicker 示例

- 关闭不适合浅色容器的深色覆盖渐变，改用系统文字颜色。首次收到选项布局后按当前选择居中。
- iPhone 18 Pro 模拟器复现原问题，并确认修复版首次进入时「中杯」清晰可见且居中。点选后顶栏同步更新，滑动停下时最近选项吸附到中心。

## 0.0.1 发布与接入

- 已发布 [0.0.1](https://github.com/qianga3/STARDesign/releases/tag/0.0.1)。
- 独立 iOS 工程已用 Xcode MCP 同时导入并链接五个产品，示例 App 构建通过。
- 模块说明、Package 地址和接入步骤见 [README](../README.md)。

## iPhone Duo 适配与交互验证

- Xcode MCP 构建并运行 iPhone Duo（iOS 27.1）。折叠外屏与展开内屏各覆盖目录和 17 个详情页的主要交互。两种尺寸均打开和关闭了半屏、全屏弹层。内屏使用 Device Hub 画布操作，以界面层级和模拟器内屏截图核对结果。
- [ScalableCarouselView](../Sources/STARUI/UI/ScalableCarouselView.swift) 裁剪到容器边界。点按按 ID 居中，页码随点按和横滑更新，窗口变化按当前页定位。内外屏已验左右点按、横滑、首末卡与返回。
- 轮播示例使用系统背景、浅色渐变与 `PageIndicatorView`，卡片在 275pt 至 420pt 间适配。外屏第 2 页展开、内屏第 4 页折回，均保持当前页居中。
- [ScaleRuler](../Sources/STARUI/UI/ScaleRuler.swift) 在视口变化时按已选值重新居中。原版同页展开时 19 跳到 0。最终版外屏选中 20 后展开仍为 20，另一次同进程内屏选到 30 后折叠、再次展开均保持 30 居中。
- 图片背景在两种状态均验证 PNG 导入、显示和移除。视频背景只验证本地 MP4 路径，移除在外屏验证。
- 验证范围为示例 App 的单窗口和静止后的折叠切换。横向刻度尺正在拖动时切换、长日志展开以及下拉拉伸过程没有取得验证证据。独立截图扩展的屏幕倍率和示例弹层的多窗口场景选择列为后续按调用场景核验项。

## STAR207 触觉反馈接入

- `import STARUI` 后可调用 [HapticFeedback.play](../Sources/STARUI/Utils/HapticFeedback.swift)。沿用 STAR207 的七种反馈和同类 120 毫秒限频，与 `HapticHelper` 共用全局开关。
- `ScaleRuler` 默认在选中值变化时播放系统选择反馈。显式设置 `rulerHapticStyle` 时使用指定冲击样式。
- Xcode MCP 构建成功。在 iPhone 18 Pro Max 模拟器上验证初始 15 居中、往返横滑 15 → 19 → 15 后仍居中，且可返回目录。物理震感以真机为准。

## OB 多选示例

- OB Multi-Select 配色用十六进制字符串，左侧共用一张原图。渐变在安全区上方结束，实色覆盖底部，禁用按钮用实色 `#ECEAE3`。
- Xcode MCP 在 iPhone 18 Pro Max 模拟器构建。核对滚动、回弹后的底色，以及选中后点击按钮边缘。

## 接续

更新组件时，同时核对目录入口和对应详情交互。需要发布时，确定版本和发布范围。
