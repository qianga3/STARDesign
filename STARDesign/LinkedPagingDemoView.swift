import STARUI
import SwiftUI

struct LinkedPagingDemoView: View {
    @State private var options = LinkedPagingDemoOptions()

    var body: some View {
        LinkedPagingDemoContent(options: options)
            .id(options)
            .background(.background)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu("Options") {
                        Toggle("Horizontal Swipe", isOn: $options.allowsHorizontalSwipe)
                        Toggle("Pin Section Header", isOn: $options.pinsSectionHeader)
                        Picker("Refresh Mode", selection: $options.refreshMode) {
                            Text("Shared Refresh").tag(LinkedPagingDemoOptions.RefreshMode.shared)
                            Text("Independent Refresh").tag(LinkedPagingDemoOptions.RefreshMode.independent)
                        }
                        Toggle("Load More", isOn: $options.allowsLoadMore)
                    }
                }
            }
    }
}

private struct LinkedPagingDemoOptions: Hashable {
    enum RefreshMode {
        case shared
        case independent
    }

    var allowsHorizontalSwipe = true
    var pinsSectionHeader = true
    var refreshMode: RefreshMode = .shared
    var allowsLoadMore = true
}

private struct LinkedPagingDemoContent: View {
    @ScaledMetric(relativeTo: .largeTitle) private var headerHeight: CGFloat = 176
    @ScaledMetric(relativeTo: .subheadline) private var sectionHeaderHeight: CGFloat = 50

    let options: LinkedPagingDemoOptions

    @State private var lists = [LinkedPagingDemoList(), LinkedPagingDemoList()]

    var body: some View {
        pagingView
            .task(id: lists[LinkedPagingPage.first.rawValue].isLoadingMore) {
                await loadNextPage(for: .first)
            }
            .task(id: lists[LinkedPagingPage.second.rawValue].isLoadingMore) {
                await loadNextPage(for: .second)
            }
    }

    private var pagingView: LinkedPagingView<LinkedPagingDemoHeader, LinkedPagingDemoTabs, LinkedPagingDemoRows> {
        LinkedPagingView(
            headerHeight: headerHeight,
            sectionHeaderHeight: sectionHeaderHeight,
            allowsHorizontalSwipe: options.allowsHorizontalSwipe,
            pinsSectionHeader: options.pinsSectionHeader,
            refresh: refresh
        ) {
            LinkedPagingDemoHeader()
        } sectionHeader: { selection in
            LinkedPagingDemoTabs(selection: selection)
        } content: { page, canPrefetch in
            LinkedPagingDemoRows(
                page: page,
                list: lists[page.rawValue],
                allowsLoadMore: options.allowsLoadMore,
                canPrefetch: canPrefetch
            ) {
                prefetchNextPage(for: page)
            }
        }
    }

    private var refresh: LinkedPagingRefresh {
        switch options.refreshMode {
        case .shared:
            .shared { await refreshLists(LinkedPagingPage.allCases) }
        case .independent:
            .independent { page in await refreshLists([page]) }
        }
    }

    private func refreshLists(_ pages: [LinkedPagingPage]) async {
        for page in pages {
            lists[page.rawValue].isLoadingMore = false
        }
        do {
            try await Task.sleep(for: .milliseconds(900))
        } catch {
            return
        }
        for page in pages {
            lists[page.rawValue].refreshCount += 1
        }
    }

    private func prefetchNextPage(for page: LinkedPagingPage) {
        let index = page.rawValue
        guard lists[index].hasMore, !lists[index].isLoadingMore else { return }
        lists[index].isLoadingMore = true
    }

    private func loadNextPage(for page: LinkedPagingPage) async {
        let index = page.rawValue
        guard lists[index].isLoadingMore else { return }
        do {
            try await Task.sleep(for: .milliseconds(150))
        } catch {
            return
        }
        lists[index].rowCount += LinkedPagingDemoList.pageSize
        lists[index].isLoadingMore = false
    }
}

private struct LinkedPagingDemoList {
    static let pageSize = 20

    var rowCount = pageSize
    var refreshCount = 0
    var isLoadingMore = false

    var hasMore: Bool { rowCount < Self.pageSize * 3 }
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
    let list: LinkedPagingDemoList
    let allowsLoadMore: Bool
    let canPrefetch: Bool
    let onPrefetch: () -> Void

    var body: some View {
        let prefix = page == .first ? "A" : "B"

        LazyVStack(alignment: .leading, spacing: 0) {
            ForEach(1...list.rowCount, id: \.self) { index in
                HStack {
                    Text("\(prefix) · \(index)")
                        .font(.body.monospacedDigit())
                    if index == 1, list.refreshCount > 0 {
                        Spacer()
                        Text("Refreshed \(list.refreshCount)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
                .padding(.horizontal, 20)
                .overlay(alignment: .bottom) {
                    Divider().padding(.leading, 20)
                }
                .overlay {
                    if allowsLoadMore, canPrefetch, list.hasMore, list.rowCount - index < 7 {
                        Color.clear
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                            .onScrollVisibilityChange(threshold: 0.01) { isVisible in
                                if isVisible {
                                    onPrefetch()
                                }
                            }
                    }
                }
            }

            if allowsLoadMore, list.hasMore {
                // 预留页尾空间，避免加载时改变列表高度。
                ZStack {
                    if list.isLoadingMore {
                        SmallLoadingView()
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 40)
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
