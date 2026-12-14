import SwiftUI

/// 共享 Header 容器中的两个独立列表。
public enum LinkedPagingPage: Int, CaseIterable {
    case first
    case second

    fileprivate var other: Self {
        self == .first ? .second : .first
    }
}

/// 两个纵向列表共用可折叠的 Header，各自保留吸顶后的正文滚动位置。
public struct LinkedPagingView<Header: View, SectionHeader: View, PageContent: View>: View {
    private let headerHeight: CGFloat
    private let sectionHeaderHeight: CGFloat
    private let allowsHorizontalSwipe: Bool
    private let pinsSectionHeader: Bool
    private let header: () -> Header
    private let sectionHeader: (Binding<LinkedPagingPage>) -> SectionHeader
    private let content: (LinkedPagingPage) -> PageContent

    @State private var selectedPage: LinkedPagingPage = .first
    @State private var positions = [ScrollPosition(y: 0), ScrollPosition(y: 0)]
    @State private var pageHeaderOffsets: [CGFloat] = [0, 0]

    /// 左右滑动只控制手势，点击分类始终可切换。关闭吸顶后，分类随正文滚出视口。
    public init(
        headerHeight: CGFloat,
        sectionHeaderHeight: CGFloat,
        allowsHorizontalSwipe: Bool = true,
        pinsSectionHeader: Bool = true,
        @ViewBuilder header: @escaping () -> Header,
        @ViewBuilder sectionHeader: @escaping (Binding<LinkedPagingPage>) -> SectionHeader,
        @ViewBuilder content: @escaping (LinkedPagingPage) -> PageContent
    ) {
        self.headerHeight = headerHeight
        self.sectionHeaderHeight = sectionHeaderHeight
        self.allowsHorizontalSwipe = allowsHorizontalSwipe
        self.pinsSectionHeader = pinsSectionHeader
        self.header = header
        self.sectionHeader = sectionHeader
        self.content = content
    }

    public var body: some View {
        pages
            .overlay(alignment: .top) {
                sharedHeaders
            }
            .clipped()
    }

    private var totalHeaderHeight: CGFloat {
        headerHeight + sectionHeaderHeight
    }

    private var collapseDistance: CGFloat {
        pinsSectionHeader ? headerHeight : totalHeaderHeight
    }

    private var headerOffset: CGFloat {
        min(pageHeaderOffsets[selectedPage.rawValue], collapseDistance)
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
        ScrollView {
            ZStack(alignment: .top) {
                // 短列表也需要足够的滚动距离来收起共享 Header。
                Color.clear.containerRelativeFrame(.vertical) { height, _ in
                    height + collapseDistance
                }

                content(page)
                    .frame(maxWidth: .infinity)
                    .padding(.top, totalHeaderHeight)
            }
        }
        .scrollIndicators(.hidden)
        .scrollPosition($positions[page.rawValue])
        .onScrollGeometryChange(for: LinkedPagingHeaderGeometry.self) { geometry in
            let topInset = geometry.contentInsets.top
            return LinkedPagingHeaderGeometry(
                offset: min(geometry.contentOffset.y + topInset, totalHeaderHeight),
                topInset: topInset
            )
        } action: { previous, current in
            updateHeaderOffset(from: previous, to: current, for: page)
        }
    }

    private func updateHeaderOffset(
        from previous: LinkedPagingHeaderGeometry,
        to current: LinkedPagingHeaderGeometry,
        for page: LinkedPagingPage
    ) {
        pageHeaderOffsets[page.rawValue] = current.offset
        guard page == selectedPage else { return }

        let sharedOffset = max(0, headerOffset)
        let otherIndex = page.other.rawValue
        let otherOffset = pageHeaderOffsets[otherIndex]

        // 顶部 inset 改变时保留较深列表的位置，直至用户主动展开共享 Header。
        let isExpandingHeader = current.offset < previous.offset
            && current.topInset == previous.topInset
            && sharedOffset < collapseDistance
        guard otherOffset != sharedOffset, isExpandingHeader || otherOffset < sharedOffset else { return }
        positions[otherIndex].scrollTo(y: sharedOffset)
    }
}

private struct LinkedPagingHeaderGeometry: Equatable {
    let offset: CGFloat
    let topInset: CGFloat
}
