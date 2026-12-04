import UIKit

/// STAR207 的交互触感。同一种反馈在 120 毫秒内只播放一次。
@MainActor
public enum HapticFeedback {
    public enum Semantic: Hashable {
        case selection
        case tap
        case pickUp
        case drop
        case success
        case warning
        case error
    }

    private static let selectionGenerator = UISelectionFeedbackGenerator()
    private static let lightGenerator = UIImpactFeedbackGenerator(style: .light)
    private static let rigidGenerator = UIImpactFeedbackGenerator(style: .rigid)
    private static let softGenerator = UIImpactFeedbackGenerator(style: .soft)
    private static let heavyGenerator = UIImpactFeedbackGenerator(style: .heavy)
    private static let mediumGenerator = UIImpactFeedbackGenerator(style: .medium)
    private static let notificationGenerator = UINotificationFeedbackGenerator()

    private static var lastPlayedAt: [Semantic: Date] = [:]
    private static let minimumInterval: TimeInterval = 0.12

    /// 按交互含义播放反馈，与 HapticHelper 共用触觉反馈开关。
    public static func play(_ semantic: Semantic) {
        guard HapticHelper.shared.isEnabled else { return }

        let now = Date()
        if let last = lastPlayedAt[semantic], now.timeIntervalSince(last) < minimumInterval {
            return
        }
        lastPlayedAt[semantic] = now

        switch semantic {
        case .selection:
            selectionGenerator.selectionChanged()
        case .tap:
            lightGenerator.impactOccurred()
        case .pickUp:
            rigidGenerator.impactOccurred(intensity: 0.9)
        case .drop:
            softGenerator.impactOccurred()
        case .success:
            mediumGenerator.impactOccurred()
        case .warning:
            heavyGenerator.impactOccurred()
        case .error:
            notificationGenerator.notificationOccurred(.error)
        }
    }
}
