import SwiftUI

/// 可滚动的通用选择器，支持垂直/水平，居中对齐并自动吸附最近项
public struct CustomPicker<Item: Hashable, Content: View>: View {
    // 数据属性
    @Binding
    private var selection: Item
    private let data: [Item]
    private let content: (Item) -> Content

    // 轴向和布局
    private var axis: Axis.Set = .vertical

    // 样式配置
    private var baseFont: Font = .system(size: 56, weight: .bold)
    private var foregroundColor: Color = .white
    private var edgeScale: CGFloat = 0.5
    private var minOpacity: Double = 0.3

    // 间距
    private var itemSpacing: CGFloat = 0

    // 单项尺寸
    private var itemSize: CGFloat = 70

    // 渐变遮罩
    private var maskBackgroundColor: Color = .init(red: 0.04, green: 0.04, blue: 0.04)
    private var gradientHeight: CGFloat = 100

    // 行为
    private var hapticStyle: UIImpactFeedbackGenerator.FeedbackStyle = .soft

    @StoredState
    private var itemPositions: [Item: CGFloat] = [:]
    @StoredState
    private var isScrolling = false

    public init(
        selection: Binding<Item>,
        data: [Item],
        @ViewBuilder content: @escaping (Item) -> Content
    ) {
        _selection = selection
        self.data = data
        self.content = content
    }

    public var body: some View {
        contentView
    }

    /// 主内容视图
    @ViewBuilder
    private var contentView: some View {
        GeometryReader { containerGeometry in
            let viewport = mainAxisSize(of: containerGeometry.size)

            ScrollViewReader { proxy in
                ZStack {
                    ScrollView(axis, showsIndicators: false) {
                        scrollViewContent(viewport: viewport, proxy: proxy)
                    }
                    .onScrollPhaseChange { previousPhase, phase in
                        isScrolling = phase == .interacting || phase == .decelerating
                        if phase == .idle && (previousPhase == .interacting || previousPhase == .decelerating),
                           let item = nearestItem(to: viewport / 2, in: itemPositions) {
                            select(item, proxy: proxy)
                        }
                    }

                    if gradientHeight > 0 {
                        startGradientMask
                        endGradientMask
                    }
                }
                .coordinateSpace(.named("picker"))
                .onChange(of: itemPositions.isEmpty) { _, isEmpty in
                    // 首次拿到选项的位置时，滚动视图才有可定位的内容。
                    guard !isEmpty else { return }

                    if data.contains(selection) {
                        proxy.scrollTo(selection, anchor: .center)
                    } else if let item = nearestItem(to: viewport / 2, in: itemPositions) {
                        selection = item
                    }
                }
                .onChange(of: selection) { _, _ in
                    HapticHelper.shared.impact(style: hapticStyle)
                }
                .onPreferenceChange(ItemPositionPreferenceKey.self) { positions in
                    itemPositions = positions
                    if isScrolling, let item = nearestItem(to: viewport / 2, in: positions), selection != item {
                        selection = item
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func scrollViewContent(viewport: CGFloat, proxy: ScrollViewProxy) -> some View {
        let inset = max(0, (viewport - itemSize) / 2)

        if axis == .vertical {
            LazyVStack(spacing: itemSpacing) {
                items(viewport: viewport, proxy: proxy)
            }
            .padding(.vertical, inset)
        } else {
            LazyHStack(spacing: itemSpacing) {
                items(viewport: viewport, proxy: proxy)
            }
            .padding(.horizontal, inset)
        }
    }

    private func items(viewport: CGFloat, proxy: ScrollViewProxy) -> some View {
        ForEach(data, id: \.self) { item in
            GeometryReader { geometry in
                let center = mainAxisCenter(of: geometry.frame(in: .named("picker")))
                let distance = abs(center - viewport / 2)
                let progress = viewport > 0 ? min(distance / (viewport * 0.4), 1) : 0

                content(item)
                    .fixedSize()
                    .font(baseFont)
                    .foregroundStyle(foregroundColor)
                    .scaleEffect(1 - (1 - edgeScale) * progress)
                    .opacity(1 - (1 - minOpacity) * Double(progress))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        select(item, proxy: proxy)
                    }
                    .preference(key: ItemPositionPreferenceKey.self, value: [item: center])
            }
            .frame(
                width: axis == .horizontal ? itemSize : nil,
                height: axis == .vertical ? itemSize : nil
            )
            .id(item)
        }
    }

    /// 起始端渐变遮罩
    @ViewBuilder
    private var startGradientMask: some View {
        if axis == .vertical {
            VStack {
                LinearGradient(
                    colors: [maskBackgroundColor, maskBackgroundColor.opacity(0)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: gradientHeight)
                Spacer()
            }
            .allowsHitTesting(false)
        } else {
            HStack {
                LinearGradient(
                    colors: [maskBackgroundColor, maskBackgroundColor.opacity(0)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: gradientHeight)
                Spacer()
            }
            .allowsHitTesting(false)
        }
    }

    /// 结束端渐变遮罩
    @ViewBuilder
    private var endGradientMask: some View {
        if axis == .vertical {
            VStack {
                Spacer()
                LinearGradient(
                    colors: [maskBackgroundColor.opacity(0), maskBackgroundColor],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: gradientHeight)
            }
            .allowsHitTesting(false)
        } else {
            HStack {
                Spacer()
                LinearGradient(
                    colors: [maskBackgroundColor.opacity(0), maskBackgroundColor],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: gradientHeight)
            }
            .allowsHitTesting(false)
        }
    }

    /// 提取主轴尺寸
    private func mainAxisSize(of size: CGSize) -> CGFloat {
        axis == .vertical ? size.height : size.width
    }

    /// 提取主轴中心位置
    private func mainAxisCenter(of frame: CGRect) -> CGFloat {
        axis == .vertical ? frame.midY : frame.midX
    }

    private func select(_ item: Item, proxy: ScrollViewProxy) {
        if selection != item {
            selection = item
        }

        withAnimation(.spring(response: 0.5, dampingFraction: 0.8, blendDuration: 0.2)) {
            proxy.scrollTo(item, anchor: .center)
        }
    }

    private func nearestItem(to center: CGFloat, in positions: [Item: CGFloat]) -> Item? {
        positions.min { abs($0.value - center) < abs($1.value - center) }?.key
    }
}

extension CustomPicker {
    /// 滚动方向
    public func pickerAxis(_ axis: Axis.Set) -> CustomPicker {
        var picker = self
        picker.axis = axis
        return picker
    }

    /// 基准字体
    public func pickerFont(_ font: Font) -> CustomPicker {
        var picker = self
        picker.baseFont = font
        return picker
    }

    /// 前景色
    public func pickerForegroundColor(_ color: Color) -> CustomPicker {
        var picker = self
        picker.foregroundColor = color
        return picker
    }

    /// 边缘项缩放比例
    public func pickerEdgeScale(_ scale: CGFloat) -> CustomPicker {
        var picker = self
        picker.edgeScale = max(0.0, min(1.0, scale))
        return picker
    }

    /// 最小透明度
    public func pickerMinOpacity(_ opacity: Double) -> CustomPicker {
        var picker = self
        picker.minOpacity = max(0.0, min(1.0, opacity))
        return picker
    }

    /// 项间距
    public func pickerItemSpacing(_ spacing: CGFloat) -> CustomPicker {
        var picker = self
        picker.itemSpacing = max(0, spacing)
        return picker
    }

    /// 单项尺寸
    public func pickerItemSize(_ size: CGFloat) -> CustomPicker {
        var picker = self
        picker.itemSize = max(0, size)
        return picker
    }

    /// 遮罩背景色
    public func pickerMaskBackground(_ color: Color) -> CustomPicker {
        var picker = self
        picker.maskBackgroundColor = color
        return picker
    }

    /// 遮罩高度
    public func pickerGradientHeight(_ height: CGFloat) -> CustomPicker {
        var picker = self
        picker.gradientHeight = max(0, height)
        return picker
    }

    /// 触觉反馈样式
    public func pickerHapticStyle(_ hapticStyle: UIImpactFeedbackGenerator.FeedbackStyle) -> CustomPicker {
        var picker = self
        picker.hapticStyle = hapticStyle
        return picker
    }
}

/// 项位置偏好键
private struct ItemPositionPreferenceKey<Item: Hashable>: PreferenceKey {
    static var defaultValue: [Item: CGFloat] { [:] }

    static func reduce(value: inout [Item: CGFloat], nextValue: () -> [Item: CGFloat]) {
        value.merge(nextValue()) { _, new in new }
    }
}
