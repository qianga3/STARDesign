import SwiftUI

/// Toast 模态展示器
@MainActor
@Observable
public final class ToastModal: ToastPresenting {
    /// 是否正在显示
    public var isPresented: Bool = false

    /// 当前 Toast 配置
    public private(set) var currentConfig: ToastConfiguration?

    /// 每次展示的独立标识，可作为 SwiftUI 视图的身份重新播放入场动画。
    public private(set) var presentationID = UUID()

    /// 当前自动隐藏任务
    private var autoDismissTask: Task<Void, Never>?

    public init() {}

    /// 通过页面上方的 ToastBannerView 展示短时更新提示。
    public func presentBanner(
        _ title: LocalizedStringResource,
        avatarEmoji: String? = nil,
        duration: TimeInterval = 3,
        animation: ToastBannerAnimation = .drop,
        action: ToastBannerAction? = nil
    ) {
        var config = ToastConfiguration(
            title: String(localized: title),
            duration: duration,
            position: .top(offset: 8)
        )
        config.banner = ToastBannerDetails(
            avatarEmoji: avatarEmoji,
            animation: animation,
            action: action
        )
        present(config: config)
    }

    /// 展示 Toast
    public func present(config: ToastConfiguration) {
        autoDismissTask?.cancel()

        // 首次展示沿用默认动画，替换时由新视图自行入场。
        withAnimation(isPresented ? nil : .default) {
            presentationID = UUID()
            currentConfig = config
            isPresented = true
        }

        let duration = config.duration
        guard duration > 0 else {
            autoDismissTask = nil
            return
        }

        autoDismissTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(duration))
            guard !Task.isCancelled else { return }

            autoDismissTask = nil
            hide()
        }
    }

    /// 隐藏 Toast
    public func dismiss() {
        // 取消自动隐藏任务
        autoDismissTask?.cancel()
        autoDismissTask = nil
        hide()
    }

    private func hide() {
        withAnimation {
            isPresented = false
            if currentConfig?.banner != nil {
                currentConfig = nil
            }
        }
    }
}
