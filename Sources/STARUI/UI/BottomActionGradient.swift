import SwiftUI

/// 固定底栏背后的渐变，让滚动内容逐渐过渡到页面底色。
public struct BottomActionGradient: View {
    private let color: Color
    private let height: CGFloat

    public init(color: Color, height: CGFloat = 120) {
        self.color = color
        self.height = height
    }

    public var body: some View {
        LinearGradient(colors: [color.opacity(0), color], startPoint: .top, endPoint: .bottom)
            .frame(height: height)
            .overlay(alignment: .bottom) {
                // 只让实色覆盖底部安全区，渐变仍在它上方结束。
                Color.clear
                    .frame(height: 1)
                    .background(color, ignoresSafeAreaEdges: .bottom)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
