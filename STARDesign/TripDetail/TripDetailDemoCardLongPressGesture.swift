import SwiftUI
import UIKit

/// 卡片长按与横滑、纵向滚动共用触控区域。
struct TripDemoCardLongPressGesture: UIGestureRecognizerRepresentable {
    enum Event {
        case began, changed, ended, cancelled
    }

    let duration: TimeInterval
    var isEnabled = true
    var canBegin: (CGPoint) -> Bool = { _ in true }
    let onEvent: (Event, CGPoint) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator(gesture: self, converter: converter)
    }

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
        let recognizer = UILongPressGestureRecognizer()
        recognizer.minimumPressDuration = duration
        recognizer.allowableMovement = 8
        recognizer.isEnabled = isEnabled
        recognizer.delegate = context.coordinator
        return recognizer
    }

    func updateUIGestureRecognizer(_ recognizer: UILongPressGestureRecognizer, context: Context) {
        context.coordinator.gesture = self
        if recognizer.minimumPressDuration != duration {
            recognizer.minimumPressDuration = duration
        }
        recognizer.isEnabled = isEnabled
    }

    func handleUIGestureRecognizerAction(_ recognizer: UILongPressGestureRecognizer, context: Context) {
        let event: Event
        switch recognizer.state {
        case .began: event = .began
        case .changed: event = .changed
        case .ended: event = .ended
        case .cancelled, .failed: event = .cancelled
        default: return
        }
        context.coordinator.gesture.onEvent(event, context.converter.location(in: .global))
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var gesture: TripDemoCardLongPressGesture
        let converter: CoordinateSpaceConverter

        init(gesture: TripDemoCardLongPressGesture, converter: CoordinateSpaceConverter) {
            self.gesture = gesture
            self.converter = converter
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            gesture.canBegin(converter.location(in: .global))
        }
    }
}
