import SwiftUI

/// 胶囊式多选行。选中状态由调用方管理，左侧使用调用方提供的图片。
public struct OnboardingOptionRow: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .footnote) private var titleSize: CGFloat = 13

    private let title: LocalizedStringResource
    private let icon: Image
    private let isSelected: Bool
    private let action: () -> Void

    public init(
        _ title: LocalizedStringResource,
        icon: Image,
        isSelected: Bool,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.isSelected = isSelected
        self.action = action
    }

    public var body: some View {
        Button {
            HapticFeedback.play(.selection)
            action()
        } label: {
            HStack(spacing: 12) {
                icon
                    .frame(width: 40, height: 40)
                    .background(
                        isSelected ? Palette.selectedIconBackground : Palette.iconBackground,
                        in: Circle()
                    )
                    .accessibilityHidden(true)

                Text(title)
                    .font(.system(size: titleSize, weight: .semibold))
                    .foregroundStyle(Palette.title)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Image(isSelected ? "OnboardingOption/selected" : "OnboardingOption/unselected", bundle: .module)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 28, height: 28)
                    .scaleEffect(isSelected || reduceMotion ? 1 : 0.85)
                    .animation(reduceMotion ? nil : .spring(duration: 0.22, bounce: 0.08), value: isSelected)
                    .accessibilityHidden(true)
            }
            .padding(12)
            .frame(minHeight: 66)
            .background(isSelected ? Color("#FFFFFF") : Palette.background, in: Capsule())
            .overlay {
                Capsule()
                    .strokeBorder(
                        isSelected ? Palette.selectedBorder.opacity(0.4) : Palette.border.opacity(0.6),
                        style: StrokeStyle(lineWidth: 2, dash: isSelected ? [] : [6, 4])
                    )
            }
            .shadow(color: Palette.shadow.opacity(isSelected ? 0.2 : 0), radius: 4, y: 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.10), value: isSelected)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private enum Palette {
        static let background = Color("#FAF8F5")
        static let selectedIconBackground = Color("#FEF08A")
        static let iconBackground = Color("#F2EEEB")
        static let title = Color("#1D1B19")
        static let selectedBorder = Color("#D9D4C7")
        static let border = Color("#D2C5B4")
        static let shadow = Color("#B4A596")
    }
}
