import SwiftUI

/// 可在普通页面内容上方显示、并可附带操作的顶部 Toast。
public struct ToastBannerView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let modal: ToastModal

    public init(modal: ToastModal) {
        self.modal = modal
    }

    public var body: some View {
        ToastPresentationLayer(isPresented: modal.isPresented) {
            if let config = modal.currentConfig,
               let banner = config.banner,
               let title = config.title,
               case let .top(offset) = config.position {
                ToastBannerCard(title: title, details: banner, modal: modal)
                    .allowsHitTesting(banner.action != nil)
                    .padding(.horizontal, 24)
                    .padding(.top, offset)
                    .transition(transition(for: banner.animation))
            }
        }
        .id(modal.presentationID)
        .transition(.identity)
    }

    private func transition(for animation: ToastBannerAnimation) -> AnyTransition {
        let fade = AnyTransition.opacity.animation(.easeInOut(duration: 0.16))
        guard animation == .drop, !reduceMotion else { return fade }

        let drop = AnyTransition.offset(y: -24)
            .combined(with: .opacity)
            .animation(.spring(duration: 0.36, bounce: 0.08))
        return .asymmetric(insertion: drop, removal: fade)
    }
}

private struct ToastBannerCard: View {
    let title: String
    let details: ToastBannerDetails
    let modal: ToastModal

    var body: some View {
        HStack(spacing: 8) {
            if let avatarEmoji = details.avatarEmoji {
                Text(verbatim: avatarEmoji)
                    .font(.system(size: 17, weight: .bold))
                    .frame(width: 32, height: 32)
                    .background(Color("#FEF08A"), in: Circle())
                    .shadow(color: .black.opacity(0.05), radius: 1, y: 1)
                    .accessibilityHidden(true)
            }

            Text(verbatim: title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Color("#1D1B19"))
                .fixedSize(horizontal: false, vertical: true)

            if let action = details.action {
                Button {
                    modal.dismiss()
                    action.handler()
                } label: {
                    Text(action.title)
                        .font(.caption2.weight(.semibold))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white)
                        .frame(minHeight: 20)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Color("#1D1B19"), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(ToastBannerTapStyle())
            }
        }
        .frame(minHeight: 32)
        .padding(.leading, 16)
        .padding(.trailing, 10)
        .padding(.vertical, 8)
        .background(.white, in: Capsule())
        .overlay {
            Capsule()
                .strokeBorder(Color("#D9D4C7").opacity(0.4), lineWidth: 2)
                .allowsHitTesting(false)
        }
        .shadow(color: Color("#3C2D1E").opacity(0.12), radius: 10, y: 4)
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct ToastBannerTapStyle: PrimitiveButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onTapGesture { configuration.trigger() }
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { configuration.trigger() }
    }
}
