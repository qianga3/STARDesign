import SwiftUI

struct ToastPresentationLayer<Content: View>: View {
    let isPresented: Bool
    @ViewBuilder let content: () -> Content

    @State private var hasAppeared = false

    var body: some View {
        ZStack {
            if isPresented && hasAppeared {
                content()
            }
        }
        .onAppear {
            withAnimation {
                hasAppeared = true
            }
        }
    }
}
