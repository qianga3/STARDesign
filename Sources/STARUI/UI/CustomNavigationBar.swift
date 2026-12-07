import SwiftUI

/// 自定义导航栏的背景样式。
public enum CustomNavigationBarBackgroundStyle: Hashable, Sendable {
    /// 随滚动进度改变透明度的颜色渐变。
    case gradient
    /// 轻薄的系统材质，保留更多滚动内容的底色。
    case clear
    /// 模糊更明显的系统材质。
    case frosted
}

/// 自定义导航栏配置
public struct CustomNavigationBarConfig: Sendable {
    /// 标题字体
    public var titleFont: Font
    /// 标题颜色，默认随背景样式调整。
    public var titleColor: Color {
        get { titleColorOverride ?? (backgroundStyle == .gradient ? Color("#F2F2F2") : .primary) }
        set { titleColorOverride = newValue }
    }

    private var titleColorOverride: Color?

    /// 背景样式
    public var backgroundStyle: CustomNavigationBarBackgroundStyle
    /// 背景渐变颜色数组
    public var backgroundColors: [Color]
    /// 导航栏高度
    public var height: CGFloat
    /// 导航栏水平内边距
    public var horizontalPadding: CGFloat
    /// 渐变背景透明度变化的滚动阈值，传入 nil 时使用 height。
    public var transitionThreshold: CGFloat

    /// 渐变背景初始透明度
    public var initialBackgroundOpacity: CGFloat

    /// 渐变背景滚动后透明度
    public var scrolledBackgroundOpacity: CGFloat

    public init(
        titleFont: Font? = nil,
        titleColor: Color? = nil,
        backgroundColors: [Color] = [Color(.systemBackground)],
        height: CGFloat = 44,
        horizontalPadding: CGFloat = 6,
        transitionThreshold: CGFloat? = 120,
        initialBackgroundOpacity: CGFloat = 0,
        scrolledBackgroundOpacity: CGFloat = 1,
        backgroundStyle: CustomNavigationBarBackgroundStyle = .gradient
    ) {
        self.titleFont = titleFont ?? .system(size: 20, weight: .medium)
        self.titleColorOverride = titleColor
        self.backgroundStyle = backgroundStyle
        self.backgroundColors = backgroundColors
        self.height = height
        self.horizontalPadding = horizontalPadding
        self.transitionThreshold = transitionThreshold ?? height
        self.initialBackgroundOpacity = initialBackgroundOpacity
        self.scrolledBackgroundOpacity = scrolledBackgroundOpacity
    }

    /// 默认配置
    @MainActor
    public static var `default` = CustomNavigationBarConfig(
        backgroundColors: [
            Color("#1A1A1A"),
            Color("#1A1A1A"),
            Color("#1A1A1A").opacity(0)
        ]
    )
}

/// 自定义导航栏的 ViewModifier
struct CustomNavigationBarModifier<LeadingView: View, TitleView: View, TrailingView: View>: ViewModifier {
    let titleView: TitleView
    let leadingView: LeadingView
    let trailingView: TrailingView
    let config: CustomNavigationBarConfig

    /// 当前滚动偏移量
    @StoredState
    private var scrollOffset: CGFloat = 0
    /// 初始偏移量（用于补偿 ScrollView 的初始位置）
    @StoredState
    private var initialOffset: CGFloat? = nil
    @StoredState
    private var glassProgress: CGFloat = 0

    private struct ScrollMetrics: Equatable {
        let offset: CGFloat
        let glassProgress: CGFloat
    }

    /// 修正后的滚动偏移量（减去初始偏移）
    private var adjustedOffset: CGFloat {
        scrollOffset - (initialOffset ?? 0)
    }

    /// 滚动进度（0 = 未滚动，1 = 完全滚动）
    private var progress: CGFloat {
        let clampedOffset = min(max(adjustedOffset, 0), config.transitionThreshold)
        return clampedOffset / config.transitionThreshold
    }

    /// 背景透明度（从初始到滚动后插值）
    private var backgroundOpacity: CGFloat {
        config.initialBackgroundOpacity + (config.scrolledBackgroundOpacity - config.initialBackgroundOpacity) * progress
    }

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: ScrollMetrics.self) { geometry in
                let offset = geometry.contentOffset.y
                let distance = offset + geometry.contentInsets.top
                return ScrollMetrics(offset: offset, glassProgress: min(max(distance / 40, 0), 1))
            } action: { _, metrics in
                // 保留渐变对 ScrollView 初始偏移的补偿。
                if initialOffset == nil, metrics.offset != 0 {
                    initialOffset = metrics.offset
                }
                scrollOffset = metrics.offset
                glassProgress = metrics.glassProgress
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                navigationBarContainer
            }
    }

    /// 导航栏容器视图
    private var navigationBarContainer: some View {
        GeometryReader { geometry in
            let safeAreaTop = geometry.safeAreaInsets.top

            // 背景高度：安全区 + 导航栏高度
            let backgroundHeight = safeAreaTop + config.height

            ZStack(alignment: .topLeading) {
                if config.backgroundStyle == .gradient {
                    gradientBackground(height: backgroundHeight)
                }

                // 导航栏内容
                ZStack {
                    // 标题居中
                    titleView

                    // leading 和 trailing 视图
                    HStack(alignment: .center) {
                        leadingView

                        Spacer()

                        trailingView
                    }
                }
                .frame(height: config.height)
                .padding(.horizontal, config.horizontalPadding)
                .background {
                    if glassProgress > 0 {
                        glassBackground
                    }
                }
            }
        }
        .frame(height: config.height)
    }

    private func gradientBackground(height: CGFloat) -> some View {
        VStack(spacing: 0) {
            LinearGradient(colors: config.backgroundColors, startPoint: .top, endPoint: .bottom)
                .opacity(backgroundOpacity)
                .frame(height: height)

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
        .ignoresSafeArea(edges: .top)
    }

    @ViewBuilder
    private var glassBackground: some View {
        switch config.backgroundStyle {
        case .gradient:
            EmptyView()
        case .clear:
            glassSurface(.ultraThinMaterial, tintOpacity: 0.05)
        case .frosted:
            glassSurface(.thinMaterial, tintOpacity: 0.15)
        }
    }

    private func glassSurface(_ material: Material, tintOpacity: Double) -> some View {
        Rectangle()
            .fill(material)
            .overlay {
                Rectangle().fill(Color.white.opacity(tintOpacity))
            }
            .mask {
                LinearGradient(
                    stops: [.init(color: .black, location: 0.88), .init(color: .clear, location: 1)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .ignoresSafeArea(.container, edges: [.top, .horizontal])
            .opacity(glassProgress)
            .allowsHitTesting(false)
    }
}

extension View {
    /// 为视图添加自定义导航栏（完整版：title + leading + trailing）
    public func customNavigationBar(
        @ViewBuilder title: () -> some View,
        @ViewBuilder leading: () -> some View,
        @ViewBuilder trailing: () -> some View,
        config: CustomNavigationBarConfig = .default
    ) -> some View {
        modifier(CustomNavigationBarModifier(
            titleView: title(),
            leadingView: leading(),
            trailingView: trailing(),
            config: config
        ))
    }

    /// 为视图添加自定义导航栏（title + leading）
    public func customNavigationBar(
        @ViewBuilder title: () -> some View,
        @ViewBuilder leading: () -> some View,
        config: CustomNavigationBarConfig = .default
    ) -> some View {
        modifier(CustomNavigationBarModifier(
            titleView: title(),
            leadingView: leading(),
            trailingView: EmptyView(),
            config: config
        ))
    }

    /// 为视图添加自定义导航栏（title + trailing）
    public func customNavigationBar(
        @ViewBuilder title: () -> some View,
        @ViewBuilder trailing: () -> some View,
        config: CustomNavigationBarConfig = .default
    ) -> some View {
        modifier(CustomNavigationBarModifier(
            titleView: title(),
            leadingView: EmptyView(),
            trailingView: trailing(),
            config: config
        ))
    }

    /// 为视图添加自定义导航栏（leading + trailing，无标题）
    public func customNavigationBar(
        @ViewBuilder leading: () -> some View,
        @ViewBuilder trailing: () -> some View,
        config: CustomNavigationBarConfig = .default
    ) -> some View {
        modifier(CustomNavigationBarModifier(
            titleView: EmptyView(),
            leadingView: leading(),
            trailingView: trailing(),
            config: config
        ))
    }

    /// 为视图添加自定义导航栏（仅 leading）
    public func customNavigationBar(
        @ViewBuilder leading: () -> some View,
        config: CustomNavigationBarConfig = .default
    ) -> some View {
        modifier(CustomNavigationBarModifier(
            titleView: EmptyView(),
            leadingView: leading(),
            trailingView: EmptyView(),
            config: config
        ))
    }

    /// 为视图添加自定义导航栏（仅 trailing）
    public func customNavigationBar(
        @ViewBuilder trailing: () -> some View,
        config: CustomNavigationBarConfig = .default
    ) -> some View {
        modifier(CustomNavigationBarModifier(
            titleView: EmptyView(),
            leadingView: EmptyView(),
            trailingView: trailing(),
            config: config
        ))
    }

    /// 为视图添加自定义导航栏（仅 title）
    public func customNavigationBar(
        @ViewBuilder title: () -> some View,
        config: CustomNavigationBarConfig = .default
    ) -> some View {
        modifier(CustomNavigationBarModifier(
            titleView: title(),
            leadingView: EmptyView(),
            trailingView: EmptyView(),
            config: config
        ))
    }

    /// 为视图添加自定义导航栏（String 标题 + leading + trailing）
    public func customNavigationBar(
        title: String?,
        @ViewBuilder leading: () -> some View,
        @ViewBuilder trailing: () -> some View,
        config: CustomNavigationBarConfig = .default
    ) -> some View {
        modifier(CustomNavigationBarModifier(
            titleView: title.map {
                Text($0)
                    .font(config.titleFont)
                    .foregroundStyle(config.titleColor)
            },
            leadingView: leading(),
            trailingView: trailing(),
            config: config
        ))
    }

    /// 为视图添加自定义导航栏（String 标题 + leading）
    public func customNavigationBar(
        title: String?,
        @ViewBuilder leading: () -> some View,
        config: CustomNavigationBarConfig = .default
    ) -> some View {
        modifier(CustomNavigationBarModifier(
            titleView: title.map {
                Text($0)
                    .font(config.titleFont)
                    .foregroundStyle(config.titleColor)
            },
            leadingView: leading(),
            trailingView: EmptyView(),
            config: config
        ))
    }

    /// 为视图添加自定义导航栏（String 标题 + trailing）
    public func customNavigationBar(
        title: String?,
        @ViewBuilder trailing: () -> some View,
        config: CustomNavigationBarConfig = .default
    ) -> some View {
        modifier(CustomNavigationBarModifier(
            titleView: title.map {
                Text($0)
                    .font(config.titleFont)
                    .foregroundStyle(config.titleColor)
            },
            leadingView: EmptyView(),
            trailingView: trailing(),
            config: config
        ))
    }

    /// 为视图添加自定义导航栏（仅 String 标题）
    public func customNavigationBar(
        title: String?,
        config: CustomNavigationBarConfig = .default
    ) -> some View {
        modifier(CustomNavigationBarModifier(
            titleView: title.map {
                Text($0)
                    .font(config.titleFont)
                    .foregroundStyle(config.titleColor)
            },
            leadingView: EmptyView(),
            trailingView: EmptyView(),
            config: config
        ))
    }
}
