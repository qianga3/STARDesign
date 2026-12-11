import SwiftUI
import UIKit

/// 选择独立窗口或当前 SwiftUI 容器作为弹层宿主。
public enum BottomAlertDisplayMode: Hashable, Sendable {
    case window
    case overlay
}

/// 按 ID 管理弹层，关闭指定层时保留其他弹层的状态。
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
        let dismissOnDrag: Bool
        let dismissOnBackgroundTap: Bool
        let content: AnyView
        let onDismiss: (() -> Void)?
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
        guard backgroundBlurRadius > 0 else { return 0 }
        let startedEntrance = displayMode == .window
            ? entries.contains { $0.drag.entranceOffset == 0 }
            : !entries.isEmpty
        return startedEntrance ? backgroundBlurRadius : 0
    }

    /// 弹层栈为空时显示。成功展示后返回该层 ID。
    @discardableResult
    public func show<Content: View>(
        position: VerticalEdge = .bottom,
        appearFrom: VerticalEdge? = nil,
        disappearTo: VerticalEdge? = nil,
        dismissOnDrag: Bool = true,
        dismissOnBackgroundTap: Bool = true,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) -> UUID? {
        guard entries.isEmpty else { return nil }
        return present(
            position: position,
            appearFrom: appearFrom,
            disappearTo: disappearTo,
            dismissOnDrag: dismissOnDrag,
            dismissOnBackgroundTap: dismissOnBackgroundTap,
            onDismiss: onDismiss,
            content: content
        )
    }

    /// 叠加一层并返回该层 ID。`onDismiss` 在该层退场完成后执行。
    /// 默认从停靠边缘入场，再向入场边缘退场。
    /// `dismissOnDrag` 和 `dismissOnBackgroundTap` 独立控制该层的下拉与点击遮罩收起。
    @discardableResult
    public func present<Content: View>(
        position: VerticalEdge = .bottom,
        appearFrom: VerticalEdge? = nil,
        disappearTo: VerticalEdge? = nil,
        dismissOnDrag: Bool = true,
        dismissOnBackgroundTap: Bool = true,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) -> UUID? {
        if displayMode == .window {
            guard let window else { return nil }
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
            dismissOnDrag: dismissOnDrag,
            dismissOnBackgroundTap: dismissOnBackgroundTap,
            content: AnyView(content()),
            onDismiss: onDismiss
        )
        withAnimation(Self.presentationAnimation) {
            entries.append(entry)
        }
        return entry.id
    }

    /// 关闭指定层。该层退场后先调用 `onDismiss`，再调用本次 `completion`。
    public func dismiss(id: UUID, completion: (() -> Void)? = nil) {
        guard let entry = entries.first(where: { $0.id == id }) else { return }
        dismiss([entry], completion: completion)
    }

    public func dismissAll() {
        dismiss(entries)
    }

    /// 活跃弹层全部退场后，按从顶层到底层的顺序通知各层，再调用 `completion`。
    public func dismissAll(completion: @escaping () -> Void) {
        dismiss(entries, completion: completion)
    }

    private func dismiss(_ dismissedEntries: [Entry], completion: (() -> Void)? = nil) {
        guard !dismissedEntries.isEmpty else { return }

        let dismissedIDs = Set(dismissedEntries.map(\.id))
        let callbacks = dismissedEntries.reversed().compactMap(\.onDismiss)
        if let top = entries.last, dismissedIDs.contains(top.id) {
            window?.endEditing(true)
        }

        order += 1
        let dismissedOrder = order
        withAnimation(.easeInOut(duration: 0.35), completionCriteria: .removed) {
            entries.removeAll { dismissedIDs.contains($0.id) }
        } completion: { [weak self] in
            if let self, self.order == dismissedOrder, self.entries.isEmpty {
                self.hideWindow()
            }

            for callback in callbacks { callback() }
            completion?()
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

    private var usesMeasuredEntrance: Bool { presenter.displayMode == .window }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ForEach(isReady ? presenter.entries : []) { entry in
                    let isTop = presenter.entries.last?.id == entry.id
                    let isPreparingEntrance = usesMeasuredEntrance && entry.drag.entranceOffset != 0
                    let canInteract = isTop && !isPreparingEntrance
                    let entranceOffset = isPreparingEntrance
                        ? entry.drag.entranceOffset ?? edgeOffset(
                            toward: entry.appearFrom, distance: geometry.size.height, in: geometry
                        )
                        : 0
                    let context = BottomAlertDragContext(
                        id: entry.id,
                        dismissOnDrag: entry.dismissOnDrag,
                        state: entry.drag,
                        presenter: presenter
                    )

                    Color.black.opacity(isPreparingEntrance ? 0 : 0.28 * entry.drag.backdropOpacity)
                        .ignoresSafeArea()
                        .onTapGesture {
                            if entry.dismissOnBackgroundTap { context.dismiss() }
                        }
                        .allowsHitTesting(canInteract)
                        .transition(.asymmetric(
                            insertion: usesMeasuredEntrance ? .identity : .opacity,
                            removal: .opacity
                        ))
                        .zIndex(Double(entry.order * 2))

                    entry.content
                        .environment(\.bottomAlertDragContext, context)
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                            entry.drag.panelHeight = height
                            prepareEntrance(for: entry, height: height, in: geometry)
                        }
                        .offset(y: entry.drag.offset + (reduceMotion ? 0 : entranceOffset))
                        .opacity(reduceMotion && isPreparingEntrance ? 0 : 1)
                        .blur(radius: isTop ? 0 : 2.5)
                        .allowsHitTesting(canInteract)
                        .accessibilityHidden(!canInteract)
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

    private func prepareEntrance(for entry: BottomAlertPresenter.Entry, height: CGFloat, in geometry: GeometryProxy) {
        guard usesMeasuredEntrance, entry.drag.entranceOffset == nil, height > 0 else { return }

        let distance = entry.appearFrom == entry.position ? height : geometry.size.height
        // 先在屏幕外完成布局，遮罩和宿主模糊跟随面板一起入场。
        withTransaction(Transaction(animation: nil)) {
            entry.drag.entranceOffset = edgeOffset(toward: entry.appearFrom, distance: distance, in: geometry)
        }
        Task { @MainActor in
            guard presenter.entries.contains(where: { $0.id == entry.id }) else { return }
            withAnimation(BottomAlertPresenter.presentationAnimation) {
                entry.drag.entranceOffset = 0
            }
        }
    }

    private func transition(for entry: BottomAlertPresenter.Entry, in geometry: GeometryProxy) -> AnyTransition {
        let insertion: AnyTransition
        if usesMeasuredEntrance {
            insertion = .identity
        } else if reduceMotion {
            insertion = .opacity
        } else {
            insertion = slide(toward: entry.appearFrom, from: entry.position, in: geometry)
                .combined(with: .opacity)
        }
        let removal = reduceMotion ? .opacity : slide(toward: entry.disappearTo, from: entry.position, in: geometry)
        return .asymmetric(insertion: insertion, removal: removal)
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
        return .offset(y: edgeOffset(toward: direction, distance: geometry.size.height, in: geometry))
    }

    private func edgeOffset(toward direction: VerticalEdge, distance: CGFloat, in geometry: GeometryProxy) -> CGFloat {
        switch direction {
        case .top:
            return -distance - geometry.safeAreaInsets.top
        case .bottom:
            return distance + geometry.safeAreaInsets.bottom
        }
    }
}

extension EnvironmentValues {
    @Entry var bottomAlertAvailableHeight: CGFloat = .greatestFiniteMagnitude
    @Entry public var bottomAlertDragContext: BottomAlertDragContext? = nil
}
