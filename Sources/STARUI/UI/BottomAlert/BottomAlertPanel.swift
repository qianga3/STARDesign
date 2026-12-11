import SwiftUI
import UIKit

/// 面板内容避让键盘，只有背景延伸到底部安全区。
public struct BottomAlertPanel<Content: View>: View {
    @Environment(\.bottomAlertAvailableHeight) private var availableHeight
    @Environment(\.bottomAlertDragContext) private var drag

    let height: CGFloat?
    @ViewBuilder let content: () -> Content

    @GestureState private var isDragging = false

    public init(height: CGFloat? = nil, @ViewBuilder content: @escaping () -> Content) {
        self.height = height
        self.content = content
    }

    public var body: some View {
        VStack(spacing: 0) {
            Capsule()
                .fill(Color(.Colors.itineraryDateText).opacity(0.45))
                .frame(width: 40, height: 5)
                .frame(maxWidth: .infinity, minHeight: 38)
                .contentShape(Rectangle())
                .gesture(handleDrag, including: drag?.dismissOnDrag == true ? .all : .none)

            content()
                .frame(maxWidth: .infinity, maxHeight: height == nil ? nil : .infinity, alignment: .top)
        }
        .frame(height: height.map { min($0, availableHeight) })
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28)
                .fill(Color(.Colors.itineraryDateSelectedText))
                .ignoresSafeArea(.all, edges: .bottom)
        }
        .onChange(of: isDragging) { _, isDragging in
            if !isDragging { drag?.state.cancel(.handle) }
        }
    }

    private var handleDrag: some Gesture {
        DragGesture(coordinateSpace: .global)
            .updating($isDragging) { _, isDragging, _ in isDragging = true }
            .onChanged { value in
                guard let drag, drag.isTop else { return }
                let translation = value.translation
                if drag.state.source == .handle || translation.height > abs(translation.width) {
                    drag.state.update(translation.height, from: .handle)
                }
            }
            .onEnded { value in
                drag?.end(.handle, projectedDistance: value.predictedEndTranslation.height)
            }
    }
}

@MainActor
@Observable
final class BottomAlertDragState {
    enum Source { case handle, scroll }

    var entranceOffset: CGFloat?
    private(set) var offset: CGFloat = 0
    @ObservationIgnored private(set) var source: Source?
    @ObservationIgnored var panelHeight: CGFloat = 1

    var backdropOpacity: Double { Double(1 - min(offset / max(panelHeight, 1), 1)) }

    func update(_ distance: CGFloat, from source: Source) {
        guard self.source == nil || self.source == source else { return }
        self.source = source
        offset = max(0, distance)
    }

    func cancel(_ source: Source) {
        guard self.source == source else { return }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { reset() }
    }

    func reset() {
        source = nil
        offset = 0
    }
}

@MainActor
public struct BottomAlertDragContext {
    let id: UUID
    let dismissOnDrag: Bool
    let state: BottomAlertDragState
    weak var presenter: BottomAlertPresenter?

    public var isTop: Bool { presenter?.entries.last?.id == id }

    public func dismiss() {
        guard isTop else { return }
        presenter?.dismiss(id: id)
    }

    func end(_ source: BottomAlertDragState.Source, projectedDistance: CGFloat) {
        guard isTop, state.source == source else { return }
        let distance = state.offset
        if distance >= 80 || (distance >= 20 && projectedDistance >= 160) {
            dismiss()
        } else {
            state.cancel(source)
        }
    }
}

/// 内容照常滚动，到达顶部后由同一次下拉手势带动面板。
public struct BottomAlertScrollView<Content: View>: View {
    @Environment(\.bottomAlertDragContext) private var drag

    @ViewBuilder let content: () -> Content

    public init(@ViewBuilder content: @escaping () -> Content) {
        self.content = content
    }

    public var body: some View {
        ScrollView {
            content()
                .background {
                    if let drag, drag.dismissOnDrag {
                        BottomAlertScrollPan(drag: drag)
                    }
                }
        }
    }
}

private struct BottomAlertScrollPan: UIViewRepresentable {
    let drag: BottomAlertDragContext

    func makeUIView(context: Context) -> PanObserver { PanObserver(drag: drag) }

    func updateUIView(_ view: PanObserver, context: Context) {
        view.connect()
    }

    static func dismantleUIView(_ view: PanObserver, coordinator: Void) {
        view.disconnect()
    }

    final class PanObserver: UIView {
        private let drag: BottomAlertDragContext
        private weak var scrollView: UIScrollView?
        private var originalBounces = true
        private var startTranslation: CGFloat?

        init(drag: BottomAlertDragContext) {
            self.drag = drag
            super.init(frame: .zero)
            isUserInteractionEnabled = false
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError() }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if window == nil {
                disconnect()
            } else {
                connect()
            }
        }

        func connect() {
            guard window != nil, scrollView == nil else { return }
            var ancestor = superview
            while let view = ancestor, !(view is UIScrollView) {
                ancestor = view.superview
            }
            guard let scrollView = ancestor as? UIScrollView else { return }
            self.scrollView = scrollView
            originalBounces = scrollView.bounces
            scrollView.bounces = false
            scrollView.panGestureRecognizer.addTarget(self, action: #selector(trackPan(_:)))
        }

        func disconnect() {
            scrollView?.panGestureRecognizer.removeTarget(self, action: #selector(trackPan(_:)))
            scrollView?.bounces = originalBounces
            scrollView = nil
            startTranslation = nil
        }

        @objc private func trackPan(_ gesture: UIPanGestureRecognizer) {
            guard let scrollView, drag.isTop else {
                startTranslation = nil
                return
            }
            let translation = gesture.translation(in: window)
            let velocity = gesture.velocity(in: window)
            let top = -scrollView.adjustedContentInset.top
            let isAtTop = scrollView.contentOffset.y <= top + 1
            let isPullingDown = velocity.y > abs(velocity.x)

            switch gesture.state {
            case .began:
                startTranslation = isAtTop && isPullingDown ? 0 : nil
            case .changed:
                if startTranslation == nil, isAtTop, isPullingDown {
                    startTranslation = translation.y
                }
                if let startTranslation {
                    let distance = translation.y - startTranslation
                    drag.state.update(distance, from: .scroll)
                    if distance <= 0, velocity.y < 0 {
                        self.startTranslation = nil
                        drag.state.cancel(.scroll)
                    } else if distance > 0, !isAtTop {
                        scrollView.contentOffset.y = top
                    }
                }
            case .ended:
                drag.end(.scroll, projectedDistance: drag.state.offset + velocity.y * 0.14)
                startTranslation = nil
            case .cancelled, .failed:
                drag.state.cancel(.scroll)
                startTranslation = nil
            default:
                break
            }
        }
    }
}
