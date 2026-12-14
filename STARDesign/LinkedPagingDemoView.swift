import STARUI
import SwiftUI

struct LinkedPagingDemoView: View {
    @ScaledMetric(relativeTo: .largeTitle) private var headerHeight: CGFloat = 176
    @ScaledMetric(relativeTo: .subheadline) private var sectionHeaderHeight: CGFloat = 50

    @State private var allowsHorizontalSwipe = true
    @State private var pinsSectionHeader = true

    var body: some View {
        LinkedPagingView(
            headerHeight: headerHeight,
            sectionHeaderHeight: sectionHeaderHeight,
            allowsHorizontalSwipe: allowsHorizontalSwipe,
            pinsSectionHeader: pinsSectionHeader
        ) {
            LinkedPagingDemoHeader()
        } sectionHeader: { selection in
            LinkedPagingDemoTabs(selection: selection)
        } content: { page in
            LinkedPagingDemoRows(page: page)
        }
        .id([allowsHorizontalSwipe, pinsSectionHeader])
        .background(.background)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu("Options") {
                    Toggle("Horizontal Swipe", isOn: $allowsHorizontalSwipe)
                    Toggle("Pin Section Header", isOn: $pinsSectionHeader)
                }
            }
        }
    }
}

private struct LinkedPagingDemoHeader: View {
    private static let videoURL = Bundle.main.url(forResource: "homeCreate", withExtension: "mp4")

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Shared Header")
                    .font(.largeTitle.bold())
                Text("Both lists share this header and keep their own scroll positions.")
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let url = Self.videoURL {
                LoopingVideoPlayer(url: url)
                    .frame(width: 100, height: 100)
            }
        }
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background)
    }
}

private struct LinkedPagingDemoTabs: View {
    @Binding var selection: LinkedPagingPage

    var body: some View {
        HStack(spacing: 0) {
            ForEach(LinkedPagingPage.allCases, id: \.self) { page in
                let isSelected = selection == page
                let title: LocalizedStringKey = page == .first ? "List A" : "List B"

                Button {
                    selection = page
                } label: {
                    Text(title)
                        .font(.subheadline.weight(isSelected ? .semibold : .regular))
                        .foregroundStyle(isSelected ? .primary : .secondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .contentShape(.rect)
                        .overlay(alignment: .bottom) {
                            if isSelected {
                                Rectangle()
                                    .fill(.primary)
                                    .frame(width: 28, height: 2)
                            }
                        }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .background(.background)
        .overlay(alignment: .bottom) { Divider() }
    }
}

private struct LinkedPagingDemoRows: View {
    let page: LinkedPagingPage

    var body: some View {
        let prefix = page == .first ? "A" : "B"
        let rowCount = page == .first ? 40 : 24

        LazyVStack(alignment: .leading, spacing: 0) {
            ForEach(1...rowCount, id: \.self) { index in
                Text("\(prefix) · \(index)")
                    .font(.body.monospacedDigit())
                    .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
                    .padding(.horizontal, 20)
                    .overlay(alignment: .bottom) {
                        Divider().padding(.leading, 20)
                    }
            }
        }
    }
}

#Preview {
    NavigationStack {
        LinkedPagingDemoView()
            .navigationTitle("LinkedPagingView")
            .navigationBarTitleDisplayMode(.inline)
    }
}
