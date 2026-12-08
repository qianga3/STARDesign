import SwiftUI

@Observable
final class TripDemoReorder {
    enum Phase {
        case dragging, waitingForLayout, landing
    }

    let source: TripDemoActivityPosition
    let activity: TripDemoActivity
    let frame: CGRect
    let grabOffset: CGFloat
    var finger: CGPoint
    var phase = Phase.dragging
    var landingOffset: CGFloat?

    var rowID: TripDemoRow.ID { .activity(activity.id) }

    init(source: TripDemoActivityPosition, activity: TripDemoActivity, frame: CGRect, finger: CGPoint) {
        self.source = source
        self.activity = activity
        self.frame = frame
        self.finger = finger
        grabOffset = finger.y - frame.minY
    }
}

/// 拖动期间只更新浮卡的位置，松手后才动画到目标行。
struct TripDemoReorderOverlay: View {
    let reorder: TripDemoReorder?
    let viewport: CGRect

    var body: some View {
        let y = reorder.map { $0.finger.y - $0.grabOffset - viewport.minY } ?? 0
        let x = reorder.map { $0.frame.minX - viewport.minX } ?? 0

        ZStack(alignment: .topLeading) {
            if let reorder {
                let anchor = UnitPoint(x: 0.5, y: reorder.grabOffset / reorder.frame.height)
                let isLanding = reorder.phase == .landing
                TripDemoActivityCard(activity: reorder.activity, isEditing: true)
                    .frame(width: reorder.frame.width, height: reorder.frame.height)
                    .scaleEffect(isLanding ? 1 : TripDemoLiftTransition.scale, anchor: anchor)
                    .opacity(isLanding && reorder.landingOffset == nil ? 0 : 1)
                    .transition(TripDemoLiftTransition(anchor: anchor, isLanding: isLanding))
            }
        }
        .animation(nil) { $0.offset(x: x, y: y) }
        .offset(y: reorder?.landingOffset ?? 0)
    }
}

private struct TripDemoLiftTransition: Transition {
    static let scale: CGFloat = 0.84

    let anchor: UnitPoint
    let isLanding: Bool

    func body(content: Content, phase: TransitionPhase) -> some View {
        let startsLifting = phase == .willAppear
        return content
            .scaleEffect(startsLifting ? 1 / Self.scale : 1, anchor: anchor)
            .shadow(color: .black.opacity(startsLifting || isLanding ? 0 : 0.12), radius: 12, y: 6)
    }
}
