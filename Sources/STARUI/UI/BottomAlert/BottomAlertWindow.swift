import SwiftUI
import UIKit

/// 选择独立窗口或当前 SwiftUI 容器作为弹层宿主。
public enum BottomAlertDisplayMode: Hashable, Sendable {
    case window
    case overlay
}

/// 关闭顶层时保留其他弹层原有状态。
@MainActor
@Observable
public final class BottomAlertPresenter {
    @MainActor
    struct Entry: Identifiable {
        nonisolated let id = UUID()
        let order: Int
        let position: VerticalEdge
        let appearFrom: VerticalEdge
        let disappearTo: VerticalEdge
        let content: AnyView
        let drag = BottomAlertDragState()
    }

    public let displayMode: BottomAlertDisplayMode
    private let backgroundBlurRadius: CGFloat

    private(set) var entries: [Entry] = []
    @ObservationIgnored weak var window: UIWindow?
    @ObservationIgnored private weak var previousKeyWindow: UIWindow?
    @ObservationIgnored private var order = 0

    static let presentationAnimation = Animation.easeOut(duration: 0.25)

    /// `backgroundBlurRadius` 控制弹层显示时宿主视图的模糊强度，默认值为 0。
    public init(displayMode: BottomAlertDisplayMode = .window, backgroundBlurRadius: CGFloat = 0) {
        self.displayMode = displayMode
        self.backgroundBlurRadius = max(0, backgroundBlurRadius)
    }

    fileprivate var activeBackgroundBlurRadius: CGFloat {
        backgroundBlurRadius > 0 && !entries.isEmpty ? backgroundBlurRadius : 0
    }

    /// 弹层栈为空时显示。未指定方向时，入场跟随位置，退场跟随入场。
    public func show<Content: View>(
        position: VerticalEdge = .bottom,
        appearFrom: VerticalEdge? = nil,
        disappearTo: VerticalEdge? = nil,
        @ViewBuilder content: () -> Content
    ) {
        guard entries.isEmpty else { return }
        present(position: position, appearFrom: appearFrom, disappearTo: disappearTo, content: content)
    }

    /// 在当前弹层栈上继续叠加一层。
    public func present<Content: View>(
        position: VerticalEdge = .bottom,
        appearFrom: VerticalEdge? = nil,
        disappearTo: VerticalEdge? = nil,
        @ViewBuilder content: () -> Content
    ) {
        if displayMode == .window {
            guard let window else { return }
            if !window.isKeyWindow {
                previousKeyWindow = window.windowScene?.keyWindow
                window.makeKeyAndVisible()
            }
        }
        if let current = entries.last {
            window?.endEditing(true)
            current.drag.reset()
        }

        order += 1
        let entrance = appearFrom ?? position
        let entry = Entry(
            order: order,
            position: position,
            appearFrom: entrance,
            disappearTo: disappearTo ?? entrance,
            content: AnyView(content())
        )
        withAnimation(Self.presentationAnimation) {
            entries.append(entry)
        }
    }

    func dismiss(id: UUID) {
        guard entries.last?.id == id else { return }
        dismiss(count: 1)
    }

    public func dismissAll() {
        dismiss(count: entries.count)
    }

    /// 退场期间保持窗口可见，最后一层离开后归还键盘所在的 key window。
    private func dismiss(count: Int) {
        guard count > 0, !entries.isEmpty else { return }
        window?.endEditing(true)
        order += 1
        let dismissedOrder = order
        withAnimation(.easeInOut(duration: 0.35), completionCriteria: .removed) {
            entries.removeLast(count)
        } completion: { [weak self] in
            guard let self, self.order == dismissedOrder, self.entries.isEmpty else { return }
            self.hideWindow()
        }
    }

    func hideWindow() {
        if window?.isKeyWindow == true, let previousKeyWindow, !previousKeyWindow.isHidden {
            previousKeyWindow.makeKey()
        }
        window?.isHidden = true
        previousKeyWindow = nil
    }
}

public extension View {
    /// 在当前视图挂载弹层。背景模糊和 Overlay 的覆盖范围由挂载容器决定。
    @MainActor
    @ViewBuilder
    func bottomAlert(presenter: BottomAlertPresenter) -> some View {
        let host = blur(radius: presenter.activeBackgroundBlurRadius)

        switch presenter.displayMode {
        case .window:
            host.background { BottomAlertWindow(presenter: presenter) }
        case .overlay:
            host.overlay { BottomAlertStack(presenter: presenter) }
        }
    }
}

/// 使用宿主视图所在的 scene，窗口随宿主视图释放。
public struct BottomAlertWindow: UIViewRepresentable {
    let presenter: BottomAlertPresenter

    public init(presenter: BottomAlertPresenter) {
        self.presenter = presenter
    }

    public func makeUIView(context: Context) -> AnchorView {
        AnchorView(presenter: presenter)
    }

    public func updateUIView(_ view: AnchorView, context: Context) {}

    public static func dismantleUIView(_ view: AnchorView, coordinator: Void) {
        view.presenter.hideWindow()
    }

    public final class AnchorView: UIView {
        let presenter: BottomAlertPresenter
        private var alertWindow: UIWindow?

        init(presenter: BottomAlertPresenter) {
            self.presenter = presenter
            super.init(frame: .zero)
            isUserInteractionEnabled = false
        }

        @available(*, unavailable)
        public required init?(coder: NSCoder) { fatalError() }

        public override func didMoveToWindow() {
            super.didMoveToWindow()
            guard let scene = window?.windowScene, alertWindow == nil else { return }

            let window = UIWindow(windowScene: scene)
            window.windowLevel = .init(rawValue: UIWindow.Level.alert.rawValue - 1)
            window.backgroundColor = .clear
            let host = UIHostingController(rootView: BottomAlertStack(presenter: presenter))
            host.view.backgroundColor = .clear
            window.rootViewController = host
            alertWindow = window
            presenter.window = window
        }
    }
}

private struct BottomAlertStack: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let presenter: BottomAlertPresenter

    @State private var isReady = false

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ForEach(isReady ? presenter.entries : []) { entry in
                    let isTop = presenter.entries.last?.id == entry.id
                    let context = BottomAlertDragContext(id: entry.id, state: entry.drag, presenter: presenter)

                    Color.black.opacity(0.28 * entry.drag.backdropOpacity)
                        .ignoresSafeArea()
                        .onTapGesture { presenter.dismiss(id: entry.id) }
                        .allowsHitTesting(isTop)
                        .transition(.opacity)
                        .zIndex(Double(entry.order * 2))

                    entry.content
                        .environment(\.bottomAlertDragContext, context)
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                            entry.drag.panelHeight = height
                        }
                        .offset(y: entry.drag.offset)
                        .blur(radius: isTop ? 0 : 2.5)
                        .allowsHitTesting(isTop)
                        .accessibilityHidden(!isTop)
                        .transition(transition(for: entry, in: geometry))
                        .frame(
                            maxWidth: .infinity,
                            maxHeight: .infinity,
                            alignment: entry.position == .top ? .top : .bottom
                        )
                        .zIndex(Double(entry.order * 2 + 1))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .environment(\.bottomAlertAvailableHeight, geometry.size.height)
        }
        .environment(presenter)
        .onGeometryChange(for: Bool.self) { $0.size.height > 0 } action: { hasLayout in
            guard hasLayout, !isReady else { return }
            // 先完成宿主布局，首次呈现时也能执行入场转场。
            DispatchQueue.main.async {
                withAnimation(BottomAlertPresenter.presentationAnimation) { isReady = true }
            }
        }
    }

    private func transition(for entry: BottomAlertPresenter.Entry, in geometry: GeometryProxy) -> AnyTransition {
        if reduceMotion { return .opacity }
        return .asymmetric(
            insertion: slide(toward: entry.appearFrom, from: entry.position, in: geometry)
                .combined(with: .opacity),
            removal: slide(toward: entry.disappearTo, from: entry.position, in: geometry)
        )
    }

    private func slide(
        toward direction: VerticalEdge,
        from position: VerticalEdge,
        in geometry: GeometryProxy
    ) -> AnyTransition {
        if direction == position {
            return .move(edge: direction == .top ? .top : .bottom)
        }
        // 向对侧滑动时，按宿主高度移出对应边缘。
        switch direction {
        case .top:
            return .offset(y: -geometry.size.height - geometry.safeAreaInsets.top)
        case .bottom:
            return .offset(y: geometry.size.height + geometry.safeAreaInsets.bottom)
        }
    }
}

extension EnvironmentValues {
    @Entry var bottomAlertAvailableHeight: CGFloat = .greatestFiniteMagnitude
    @Entry public var bottomAlertDragContext: BottomAlertDragContext? = nil
}
