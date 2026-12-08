import SwiftUI
import UIKit

/// 卡面整体移出原有页边距，固定底板随位移逐步揭开。
struct TripDemoSwipeRow: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let activity: TripDemoActivity
    let isEditing: Bool
    let onLongPress: ((TripDemoCardLongPressGesture.Event, CGPoint) -> Void)?
    @Binding var revealedActivityID: String?

    @State private var rowWidth: CGFloat = 0
    @State private var dragOrigin: CGFloat?
    @State private var translation: CGFloat = 0

    private var actions: [TripDemoSwipeAction] { activity.category.swipeActions }
    private var isRevealed: Bool { revealedActivityID == activity.id }
    private var actionWidth: CGFloat { min(68, max(0, rowWidth - 36) / CGFloat(actions.count)) }
    private var revealWidth: CGFloat { actionWidth * CGFloat(actions.count) }
    private var restingOffset: CGFloat { isRevealed ? -revealWidth : 0 }
    private var offset: CGFloat { min(0, max(-revealWidth, (dragOrigin ?? restingOffset) + translation)) }

    private var swipeAnimation: Animation? {
        reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.82)
    }

    var body: some View {
        card
            .offset(x: offset)
            .background(alignment: .trailing) {
                actionPanel
            }
            .contentShape(Rectangle())
            .gesture(TripDemoHorizontalPan(onChanged: updateSwipe, onEnded: finishSwipe, onCancelled: cancelSwipe))
            .accessibilityAction(named: Text("Show options")) {
                revealedActivityID = activity.id
            }
            .accessibilityAction(named: Text("Hide options")) {
                if isRevealed { revealedActivityID = nil }
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { rowWidth = $0 }
            .animation(swipeAnimation, value: isRevealed)
    }

    @ViewBuilder
    private var card: some View {
        let face = TripDemoActivityCard(activity: activity, isEditing: isEditing)
            .contentShape(Rectangle())
        if let onLongPress {
            face.gesture(TripDemoCardLongPressGesture(duration: 1.5, onEvent: onLongPress))
        } else {
            face
        }
    }

    private var actionPanel: some View {
        let visibleWidth = -offset
        let step = visibleWidth / CGFloat(actions.count)
        let isFullyRevealed = isRevealed && dragOrigin == nil
        let shape = RoundedRectangle(cornerRadius: 18)

        return shape
            .fill(actions[0].color)
            .overlay(alignment: .trailing) {
                ZStack(alignment: .leading) {
                    ForEach(Array(actions.enumerated()), id: \.element) { index, action in
                        Text(LocalizedStringKey(action.rawValue))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                            .minimumScaleFactor(0.75)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 2)
                            .frame(width: actionWidth)
                            .frame(maxHeight: .infinity)
                            .background(action.color)
                            .accessibilityHidden(!isFullyRevealed)
                            .offset(x: CGFloat(index) * step)
                    }
                }
                .frame(width: visibleWidth, alignment: .leading)
                .clipped()
            }
            .clipShape(shape)
            .opacity(visibleWidth > 0 ? 1 : 0)
            .allowsHitTesting(false)
    }

    private func updateSwipe(_ value: CGFloat) {
        if dragOrigin == nil {
            guard (isRevealed ? abs(value) : -value) >= 24 else { return }
            dragOrigin = restingOffset
            if !isRevealed { revealedActivityID = nil }
        }
        translation = value
    }

    private func finishSwipe(_ value: CGFloat, _ velocity: CGFloat) {
        guard let dragOrigin else { return }
        let projected = dragOrigin + value + min(max(velocity, -1_600), 1_600) * 0.1
        withAnimation(swipeAnimation) {
            revealedActivityID = projected < -revealWidth / 2 ? activity.id : nil
            resetSwipe()
        }
    }

    private func cancelSwipe() {
        withAnimation(swipeAnimation, resetSwipe)
    }

    private func resetSwipe() {
        dragOrigin = nil
        translation = 0
    }
}

private extension TripDemoSwipeAction {
    var color: Color {
        switch self {
        case .replace: Color(uiColor: .secondarySystemGroupedBackground).mix(with: .yellow, by: 0.23)
        case .delete: Color(uiColor: .secondarySystemGroupedBackground).mix(with: .red, by: 0.20)
        case .duplicate: Color(uiColor: .secondarySystemGroupedBackground).mix(with: .blue, by: 0.19)
        case .editTime: Color(uiColor: .secondarySystemGroupedBackground).mix(with: .gray, by: 0.16)
        }
    }
}

/// 横向速度占优时才接管手势，纵向滑动仍交给 List。
private struct TripDemoHorizontalPan: UIGestureRecognizerRepresentable {
    let onChanged: (CGFloat) -> Void
    let onEnded: (CGFloat, CGFloat) -> Void
    let onCancelled: () -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator()
    }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let recognizer = UIPanGestureRecognizer()
        recognizer.maximumNumberOfTouches = 1
        recognizer.delegate = context.coordinator
        return recognizer
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        let translation = recognizer.translation(in: recognizer.view).x
        switch recognizer.state {
        case .began, .changed: onChanged(translation)
        case .ended: onEnded(translation, recognizer.velocity(in: recognizer.view).x)
        case .cancelled: onCancelled()
        default: break
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return false }
            let velocity = pan.velocity(in: pan.view)
            return abs(velocity.x) > abs(velocity.y)
        }
    }
}
