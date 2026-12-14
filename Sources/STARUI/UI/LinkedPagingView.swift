import SwiftUI

/// 共享 Header 容器中的两个独立列表。
public enum LinkedPagingPage: Int, CaseIterable {
    case first
    case second
}

/// 共用刷新从容器顶部显示；独立刷新随各列表内容显示。
public enum LinkedPagingRefresh {
    case shared(@MainActor () async -> Void)
    case independent(@MainActor (LinkedPagingPage) async -> Void)
}

/// 两个纵向列表共用可折叠的 Header，各自保留吸顶后的正文滚动位置。
public struct LinkedPagingView<Header: View, SectionHeader: View, PageContent: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let loadingHeight: CGFloat = 40
    private let headerHeight: CGFloat
    private let sectionHeaderHeight: CGFloat
    private let allowsHorizontalSwipe: Bool
    private let pinsSectionHeader: Bool
    private let refresh: LinkedPagingRefresh?
    private let header: () -> Header
    private let sectionHeader: (Binding<LinkedPagingPage>) -> SectionHeader
    private let content: (LinkedPagingPage, Bool) -> PageContent

    @State private var selectedPage: LinkedPagingPage = .first
    @State private var positions = [ScrollPosition(y: 0), ScrollPosition(y: 0)]
    @State private var pageHeaderOffsets: [CGFloat] = [0, 0]
    @State private var headerCollapse: CGFloat = 0
    @State private var movingPages: Set<LinkedPagingPage> = []
    @State private var sharedRefreshPage: LinkedPagingPage?
    @State private var refreshTasks: [RefreshTarget: Task<Void, Never>] = [:]

    private enum RefreshTarget: Hashable {
        case shared
        case page(LinkedPagingPage)
    }

    /// 左右滑动只控制手势，点击分类始终可切换。关闭吸顶后，分类随正文滚出视口。
    /// content 的第二个参数表示该页已选中且未处于下拉刷新，可触发分页。
    public init(
        headerHeight: CGFloat,
        sectionHeaderHeight: CGFloat,
        allowsHorizontalSwipe: Bool = true,
        pinsSectionHeader: Bool = true,
        refresh: LinkedPagingRefresh? = nil,
        @ViewBuilder header: @escaping () -> Header,
        @ViewBuilder sectionHeader: @escaping (Binding<LinkedPagingPage>) -> SectionHeader,
        @ViewBuilder content: @escaping (LinkedPagingPage, Bool) -> PageContent
    ) {
        self.headerHeight = headerHeight
        self.sectionHeaderHeight = sectionHeaderHeight
        self.allowsHorizontalSwipe = allowsHorizontalSwipe
        self.pinsSectionHeader = pinsSectionHeader
        self.refresh = refresh
        self.header = header
        self.sectionHeader = sectionHeader
        self.content = content
    }

    public init(
        headerHeight: CGFloat,
        sectionHeaderHeight: CGFloat,
        allowsHorizontalSwipe: Bool = true,
        pinsSectionHeader: Bool = true,
        @ViewBuilder header: @escaping () -> Header,
        @ViewBuilder sectionHeader: @escaping (Binding<LinkedPagingPage>) -> SectionHeader,
        @ViewBuilder content: @escaping (LinkedPagingPage) -> PageContent
    ) {
        self.init(
            headerHeight: headerHeight,
            sectionHeaderHeight: sectionHeaderHeight,
            allowsHorizontalSwipe: allowsHorizontalSwipe,
            pinsSectionHeader: pinsSectionHeader,
            header: header,
            sectionHeader: sectionHeader
        ) { page, _ in
            content(page)
        }
    }

    public var body: some View {
        let refreshPage = sharedRefreshPage ?? selectedPage

        pages
            .overlay(alignment: .top) {
                sharedHeaders
            }
            // 共用刷新只移动显示位置，让系统分页保留原来的视口和手势。
            .offset(y: refreshHeight(for: .shared, on: refreshPage))
            .overlay(alignment: .top) {
                refreshSpace(for: .shared, on: refreshPage)
            }
            .clipped()
            .onChange(of: selectedPage) { _, page in
                let index = page.rawValue
                let offset = pageHeaderOffsets[index]
                // 新页仍在顶部时补足折叠距离，后续下滑可以自然展开 Header。
                if offset >= 0, offset < headerCollapse {
                    positions[index].scrollTo(y: headerCollapse)
                }
            }
            .onDisappear {
                refreshTasks.values.forEach { $0.cancel() }
                refreshTasks.removeAll()
                sharedRefreshPage = nil
                movingPages.removeAll()
            }
    }

    private var totalHeaderHeight: CGFloat {
        headerHeight + sectionHeaderHeight
    }

    private var collapseDistance: CGFloat {
        pinsSectionHeader ? headerHeight : totalHeaderHeight
    }

    private var headerOffset: CGFloat {
        headerCollapse - sharedPull
    }

    private var sharedPull: CGFloat {
        if case .independent = refresh { return 0 }
        return pullDistance(for: sharedRefreshPage ?? selectedPage)
    }

    private func pullDistance(for page: LinkedPagingPage) -> CGFloat {
        max(0, -pageHeaderOffsets[page.rawValue])
    }

    private func contentOffset(for page: LinkedPagingPage) -> CGFloat {
        let collapse = max(0, pageHeaderOffsets[page.rawValue])
        if case .independent = refresh { return collapse - headerCollapse }
        // 共用回弹由发起页带动，横滑切页时两页可见内容跟随同一段距离。
        return collapse - headerOffset - pullDistance(for: page)
    }

    private var sharedHeaders: some View {
        VStack(spacing: 0) {
            header()
                .frame(maxWidth: .infinity)
                .frame(height: headerHeight)
                .allowsHitTesting(false)
                .accessibilityHidden(headerOffset >= headerHeight)

            sectionHeader($selectedPage)
                .frame(maxWidth: .infinity)
                .frame(height: sectionHeaderHeight)
                .accessibilityHidden(headerOffset >= totalHeaderHeight)
        }
        .offset(y: -headerOffset)
    }

    @ViewBuilder
    private var pages: some View {
        if allowsHorizontalSwipe {
            TabView(selection: $selectedPage) {
                ForEach(LinkedPagingPage.allCases, id: \.self) { page in
                    verticalPage(page)
                        .tag(page)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
        } else {
            ZStack {
                ForEach(LinkedPagingPage.allCases, id: \.self) { page in
                    let isSelected = selectedPage == page
                    verticalPage(page)
                        .opacity(isSelected ? 1 : 0)
                        .allowsHitTesting(isSelected)
                        .accessibilityHidden(!isSelected)
                }
            }
        }
    }

    private func verticalPage(_ page: LinkedPagingPage) -> some View {
        let canPrefetch = page == selectedPage
            && refreshTasks[.shared] == nil
            && refreshTasks[.page(page)] == nil

        return ScrollView {
            ZStack(alignment: .top) {
                // 短列表也需要足够的滚动距离来收起共享 Header。
                Color.clear.containerRelativeFrame(.vertical) { height, _ in
                    height + collapseDistance
                }

                VStack(spacing: 0) {
                    refreshSpace(for: .page(page), on: page)
                    content(page, canPrefetch)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, totalHeaderHeight)
                // 对齐共享 Header，同时保留系统 ScrollView 自己的滚动位置。
                .offset(y: contentOffset(for: page))
            }
        }
        .scrollIndicators(.hidden)
        .scrollPosition($positions[page.rawValue])
        .onScrollGeometryChange(for: LinkedPagingHeaderGeometry.self) { geometry in
            let topInset = geometry.contentInsets.top
            return LinkedPagingHeaderGeometry(
                offset: geometry.contentOffset.y + topInset,
                topInset: topInset
            )
        } action: { previous, current in
            updateHeaderOffset(from: previous, to: current, for: page)
        }
        .onScrollPhaseChange { previous, phase, context in
            updateScrollPhase(phase, for: page)
            guard page == selectedPage, previous == .interacting else { return }
            let geometry = context.geometry
            let offset = geometry.contentOffset.y + geometry.contentInsets.top
            if offset <= -56 {
                beginRefresh(for: page)
            }
        }
    }

    private func refreshHeight(for target: RefreshTarget, on page: LinkedPagingPage) -> CGFloat {
        guard refreshTasks[target] != nil else { return 0 }
        // 系统还在回弹时，只补齐它已经收回的空间。
        return max(0, loadingHeight - pullDistance(for: page))
    }

    private func refreshSpace(for target: RefreshTarget, on page: LinkedPagingPage) -> some View {
        let isRefreshing = refreshTasks[target] != nil
        let pull = pullDistance(for: page)
        let reservedHeight = refreshHeight(for: target, on: page)
        let visibleHeight = isRefreshing ? pull + reservedHeight : 0

        return Color.clear
            .frame(height: reservedHeight)
            .overlay(alignment: .bottom) {
                ZStack(alignment: .bottom) {
                    if isRefreshing {
                        SmallLoadingView()
                            .frame(height: loadingHeight)
                            .transition(.opacity)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: visibleHeight, alignment: .bottom)
                .clipped()
                // 共用占位在滚动容器外，加载动画还需跟随容器里的回弹。
                .offset(y: target == .shared ? pull : 0)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(!isRefreshing)
    }

    private func updateScrollPhase(_ phase: ScrollPhase, for page: LinkedPagingPage) {
        if phase == .interacting || phase == .decelerating {
            movingPages.insert(page)
        } else {
            movingPages.remove(page)
        }
    }

    private func beginRefresh(for page: LinkedPagingPage) {
        let target: RefreshTarget
        let action: @MainActor () async -> Void
        switch refresh {
        case .shared(let refresh):
            target = .shared
            action = refresh
        case .independent(let refresh):
            target = .page(page)
            action = { await refresh(page) }
        case nil:
            return
        }

        guard refreshTasks[target] == nil else { return }
        if target == .shared {
            sharedRefreshPage = page
        }
        refreshTasks[target] = Task {
            await action()
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? nil : .smooth(duration: 0.28)) {
                refreshTasks[target] = nil
                if target == .shared {
                    sharedRefreshPage = nil
                }
            }
        }
    }

    private func updateHeaderOffset(
        from previous: LinkedPagingHeaderGeometry,
        to current: LinkedPagingHeaderGeometry,
        for page: LinkedPagingPage
    ) {
        let pageOffset = min(current.offset, collapseDistance)
        if pageHeaderOffsets[page.rawValue] != pageOffset {
            pageHeaderOffsets[page.rawValue] = pageOffset
        }
        guard page == selectedPage, movingPages.contains(page),
              current.topInset == previous.topInset else { return }

        let oldOffset = max(0, previous.offset)
        let newOffset = max(0, current.offset)
        // 深处向回滚动时保持吸顶，接近列表首部才开始展开 Header。
        let delta = newOffset >= oldOffset
            ? newOffset - oldOffset
            : min(newOffset, collapseDistance) - min(oldOffset, collapseDistance)
        let collapse = min(max(0, headerCollapse + delta), collapseDistance)
        if headerCollapse != collapse {
            headerCollapse = collapse
        }
    }
}

private struct LinkedPagingHeaderGeometry: Equatable {
    let offset: CGFloat
    let topInset: CGFloat
}
