import Lottie
import SwiftUI

/// STAR207 的小号加载动画，可用于列表刷新和分页。
public struct SmallLoadingView: View {
    public init() {}

    public var body: some View {
        LottieView(animation: .named("loadingSmall", bundle: .module))
            .resizable()
            .looping()
            .backgroundBehavior(.pauseAndRestore)
            .configure(\.contentMode, to: .scaleAspectFit)
            .frame(width: 88, height: 28)
            .allowsHitTesting(false)
            .accessibilityLabel(Text("Loading"))
    }
}
