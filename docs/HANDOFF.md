# 当前交接 · 2026-12-14

## 当前状态

- [STARDesign](../Package.swift) 提供五个产品，[示例目录](../STARDesign/ContentView.swift) 引用本地 Package。
- STARUI 接入 Lottie 4.6.1。
- LinkedPagingView Demo 共用或独立刷新用 loadingSmall，少于 7 条预取，每次 20 条、最多 60 条，Mock 150 ms。切换开关时重建。
- 共享 Header 视频效果已确认。用 STARUI `LoopingVideoPlayer` 播放 STAR207 的 `homeCreate.mp4`。

## 验证

- Xcode MCP 构建通过，Header 视频已入包，仅确认路径。18 Pro 此前已验分页阈值、开关、刷新与独立 Header 固定；横滑、吸顶及 Duo 已验。
- 导航栏三档效果已确认。iPhone 18 Pro Max 已验首屏同色与同位置切换。Duo 已验展开保留通透和滚动位置。
- iPhone 18 Pro Max 已验顶部 Toast 连续触发后重新入场并重新计时，支持下落和淡入、查看更新，上划无响应。效果已确认。
- CodeGraph 已同步，已检索 BottomAlert、导航栏、Toast、OB 和 TripDetail。
- 已验目录往返、系统弹窗保存反馈及窗口 Toast 重复触发与自动关闭。
- BottomAlert 效果已确认。18 Pro 已验短面板、Window 同步入场、关 B 保留 C 键盘与回调及收起开关。
- TripDetail 效果已确认。18 Pro 已验连续跨日后 Done、日期定位与列表手势。
- 图片和视频背景详情通过「文件」选择媒体。导入验证见 iPhone Duo 验证记录。

## CustomPicker 示例

- 关闭不适合浅色容器的深色覆盖渐变，改用系统文字颜色。首次收到选项布局后按当前选择居中。
- iPhone 18 Pro 已验「中杯」首帧清晰居中、点选更新顶栏、停滑后吸附最近选项。

## 0.0.1 发布与接入

- 已发布 [0.0.1](https://github.com/qianga3/STARDesign/releases/tag/0.0.1)。独立 iOS 工程已用 Xcode MCP 构建并链接五个产品，模块与接入见 [README](../README.md)。

## iPhone Duo 适配与交互验证

- iPhone Duo（iOS 27.1）经 Xcode MCP 构建运行，两种尺寸覆盖目录、17 个详情页及半屏和全屏弹层。内屏由 Device Hub 操作，核对层级和截图。
- [ScalableCarouselView](../Sources/STARUI/UI/ScalableCarouselView.swift) 裁剪到容器边界。点按按 ID 居中，页码随点按和横滑更新，窗口变化按当前页定位。内外屏已验左右点按、横滑、首末卡与返回。
- 轮播示例使用系统背景、浅色渐变与 `PageIndicatorView`，卡片在 275pt 至 420pt 间适配。外屏第 2 页展开、内屏第 4 页折回，均保持当前页居中。
- [ScaleRuler](../Sources/STARUI/UI/ScaleRuler.swift) 在视口变化时按已选值重新居中。修复展开时 19 跳到 0。外屏从 20 展开、内屏从 30 折叠再展开，均保持当前值居中。
- 图片背景在两种状态均验证 PNG 导入、显示和移除。视频背景只验证本地 MP4 路径，移除在外屏验证。
- 已验单窗口静止时折叠切换。刻度尺拖动中切换、长日志展开、下拉拉伸、独立截图倍率、弹层多窗口场景待验。

## STAR207 触觉反馈接入

- `import STARUI` 后可调用 [HapticFeedback.play](../Sources/STARUI/Utils/HapticFeedback.swift)。沿用 STAR207 的七种反馈和同类 120 毫秒限频，与 `HapticHelper` 共用全局开关。
- `ScaleRuler` 默认在选中值变化时播放系统选择反馈。显式设置 `rulerHapticStyle` 时使用指定冲击样式。
- Xcode MCP 构建成功。在 iPhone 18 Pro Max 模拟器上验证初始 15 居中、往返横滑 15 → 19 → 15 后仍居中，且可返回目录。物理震感以真机为准。

## OB 多选示例

- OB Multi-Select 配色用十六进制字符串，左侧共用一张原图。渐变在安全区上方结束，实色覆盖底部，禁用按钮用实色 `#ECEAE3`。
- Xcode MCP 在 iPhone 18 Pro Max 模拟器构建。核对滚动、回弹后的底色，以及选中后点击按钮边缘。

## 接续

更新组件时，同时核对目录入口和对应详情交互。需要发布时，确定版本和发布范围。
