import STARUI
import SwiftUI

/// 两种版式共用行程数据，只在切换时交接当前行。
struct TripDetailDemo: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var itinerary = TripDemoItinerary.sample
    @State private var isEditing = false
    @State private var modeHandoff: TripDemoModeHandoff?
    @State private var browsingRequest: TripDemoScrollRequest?
    @State private var editingRequest: TripDemoScrollRequest?
    @State private var editingPosition = ScrollPosition(idType: TripDemoRow.ID.self)
    @State private var dateSelection = TripDemoDateSelection()
    @State private var revealedActivityID: String?
    @State private var editingViewport = CGRect.zero
    @State private var editingBottomPadding: CGFloat = 12
    @State private var editingLayout = TripDemoScrollLayout()
    @State private var reorder: TripDemoReorder?
    @State private var destination: TripDemoActivityPosition?
    @State private var autoScrollEdge: VerticalEdge?

    private let rowSpacing: CGFloat = 10

    private var reorderAnimation: Animation? {
        reduceMotion ? nil : .spring(duration: 0.30, bounce: 0)
    }

    private var readingRow: TripDemoRow? {
        let rows = itinerary.rows
        if isEditing {
            let readingY = editingLayout.range.offset + 20
            return rows.first { row in
                editingLayout.frames.rows[row.id].map { $0.maxY > readingY } ?? false
            }
        }
        return rows.first { $0.id == dateSelection.browsingRowID }
    }

    var body: some View {
        VStack(spacing: 0) {
            TripDemoDateStrip(days: itinerary.days, selection: dateSelection, onSelect: selectDay)
            ZStack {
                if !isEditing || modeHandoff != nil {
                    TripDemoBrowsingPane(
                        rows: itinerary.rows,
                        spacing: rowSpacing,
                        request: browsingRequest,
                        onVisibleRowChange: { row, dayID in
                            guard !isEditing || modeHandoff?.editing == false else { return }
                            dateSelection.browsingRowID = row.id
                            dateSelection.readingDayID = dayID
                        },
                        onPositioned: showPreparedMode,
                        onScrollStart: {
                            if !isEditing { beginManualScroll() }
                        },
                        rowView: { browsingRow($0) }
                    )
                    .opacity(isEditing ? 0 : 1)
                    .allowsHitTesting(!isEditing)
                    .accessibilityHidden(isEditing)
                    .transition(.opacity)
                }
                if isEditing || modeHandoff != nil {
                    editingPane
                        .opacity(isEditing ? 1 : 0)
                        .allowsHitTesting(isEditing)
                        .accessibilityHidden(!isEditing)
                        .transition(.opacity)
                        .zIndex(1)
                }
            }
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    setEditing(!isEditing)
                } label: {
                    if isEditing {
                        Text("Done").bold()
                    } else {
                        Text("Edit")
                    }
                }
            }
        }
        .task(id: modeHandoff) { [handoff = modeHandoff] in
            guard let handoff else { return }
            // 如果系统未回报定位，按时完成本次切换。
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            showPreparedMode(for: handoff.request)
        }
        .task(id: reorder?.phase) {
            guard reorder?.phase == .waitingForLayout else { return }
            // 懒加载时，落点如果已经离开视口，淡出浮卡。
            try? await Task.sleep(for: .milliseconds(300))
            if !Task.isCancelled { settleReorder(on: nil) }
        }
        .task(id: autoScrollEdge) { [edge = autoScrollEdge] in
            guard let edge else { return }
            while !Task.isCancelled, autoScrollEdge == edge {
                autoScroll(toward: edge)
                try? await Task.sleep(for: .milliseconds(16))
            }
        }
    }

    private var editingPane: some View {
        VStack(spacing: 0) {
            Text("Touch and hold a card to reorder.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.bottom, 8)
            editingScrollView
        }
    }

    private var editingScrollView: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: rowSpacing) {
                    ForEach(Array(itinerary.days.enumerated()), id: \.element.id) { index, day in
                        editingDay(day, at: index)
                            .id(TripDemoRow.ID.day(day.id))
                    }
                }
                .padding(.horizontal, 24)
                .coordinateSpace(.named(TripDemoScrollSpace.content))
                .onGeometryChange(for: CGPoint.self) { $0.frame(in: .global).origin } action: { origin in
                    editingLayout.contentOrigin = origin
                    refreshReorder()
                }
                .padding(.bottom, editingBottomPadding)
            }
            .scrollPosition($editingPosition)
            .onChange(of: editingRequest, initial: true) { _, request in
                editingLayout.pendingRequest = request
                editingLayout.didRevealDay = false
                editingLayout.requestedOffset = nil
                positionEditor(using: proxy)
            }
            .onPreferenceChange(TripDemoRowFrames.self) { frames in
                editingLayout.frames = frames
                updateEditingBottomPadding()
                positionEditor(using: proxy)
                if isEditing {
                    refreshReadingDay()
                    refreshReorder()
                    if let landing = frames.landing { settleReorder(on: landing) }
                }
            }
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
                editingViewport = frame
                updateEditingBottomPadding()
                positionEditor(using: proxy)
            }
            .onScrollGeometryChange(for: TripDemoScrollRange.self) { geometry in
                let length = geometry.contentSize.height + geometry.contentInsets.top + geometry.contentInsets.bottom
                return TripDemoScrollRange(
                    offset: geometry.contentOffset.y + geometry.contentInsets.top,
                    maximum: max(0, length - geometry.containerSize.height)
                )
            } action: { _, range in
                editingLayout.range = range
                editingLayout.hasMeasuredViewport = true
                positionEditor(using: proxy)
                if isEditing {
                    refreshReadingDay()
                    updateAutoScrollEdge()
                }
            }
            .onScrollPhaseChange { _, phase in
                guard isEditing, phase == .interacting else { return }
                beginManualScroll()
                if let reorder, reorder.phase != .dragging { clearReorder() }
            }
            .gesture(
                TripDemoCardLongPressGesture(
                    duration: 0.35,
                    isEnabled: isEditing && modeHandoff == nil,
                    canBegin: { reorder == nil && activityAtPoint($0) != nil },
                    onEvent: handleReorder
                )
            )
            .overlay(alignment: .topLeading) {
                TripDemoReorderOverlay(reorder: reorder, viewport: editingViewport)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .clipped()
        }
    }

    private func editingDay(_ day: TripDemoDay, at dayIndex: Int) -> some View {
        VStack(spacing: rowSpacing) {
            editingRow(.day(day), dayIndex: dayIndex, rowIndex: -1) {
                TripDemoDayHeader(day: day)
            }
            ForEach(Array(day.activities.enumerated()), id: \.element.id) { index, activity in
                let row = TripDemoRow.activity(dayID: day.id, activity)
                let isReordering = reorder?.rowID == row.id
                editingRow(row, dayIndex: dayIndex, rowIndex: index) {
                    TripDemoSwipeRow(
                        activity: activity,
                        isEditing: true,
                        onLongPress: nil,
                        revealedActivityID: $revealedActivityID
                    )
                    .accessibilityActions {
                        Button("Move up") { moveForAccessibility(activity.id, direction: .top) }
                        Button("Move down") { moveForAccessibility(activity.id, direction: .bottom) }
                    }
                    // 直到浮卡归位才重新显示真实卡片。
                    .animation(nil) { $0.opacity(isReordering ? 0 : 1) }
                    .accessibilityHidden(isReordering)
                }
            }
        }
        .background {
            GeometryReader { geometry in
                Color.clear.preference(
                    key: TripDemoRowFrames.self,
                    value: TripDemoRowFrames(days: [day.id: geometry.frame(in: .named(TripDemoScrollSpace.content))])
                )
            }
        }
    }

    private func editingRow<Content: View>(
        _ row: TripDemoRow,
        dayIndex: Int,
        rowIndex: Int,
        @ViewBuilder content: () -> Content
    ) -> some View {
        let isLandingRow = reorder?.rowID == row.id && reorder?.phase == .waitingForLayout
        return content()
            .offset(y: previewOffset(dayIndex: dayIndex, rowIndex: rowIndex))
            .background {
                GeometryReader { geometry in
                    let frame = geometry.frame(in: .named(TripDemoScrollSpace.content))
                    Color.clear.preference(
                        key: TripDemoRowFrames.self,
                        value: TripDemoRowFrames(rows: [row.id: frame], landing: isLandingRow ? frame : nil)
                    )
                }
            }
    }

    @ViewBuilder
    private func browsingRow(_ row: TripDemoRow) -> some View {
        switch row {
        case .day(let day):
            TripDemoDayHeader(day: day)
        case .activity(_, let activity):
            TripDemoSwipeRow(
                activity: activity,
                isEditing: false,
                onLongPress: { event, _ in
                    if event == .began { setEditing(true, anchor: row) }
                },
                revealedActivityID: $revealedActivityID
            )
            .accessibilityAction(named: Text("Edit itinerary")) {
                setEditing(true, anchor: row)
            }
        }
    }

    private func beginManualScroll() {
        dateSelection.requestedDayID = nil
        if isEditing { editingLayout.pendingRequest = nil }
        revealedActivityID = nil
    }

    private func selectDay(_ id: Int) {
        if let handoff = modeHandoff { showPreparedMode(for: handoff.request) }
        revealedActivityID = nil
        dateSelection.requestedDayID = id
        let request = TripDemoScrollRequest(rowID: .day(id), dayID: id)
        if isEditing {
            editingRequest = request
        } else {
            browsingRequest = request
        }
    }

    private func setEditing(_ editing: Bool, anchor: TripDemoRow? = nil) {
        guard isEditing != editing else { return }
        if let handoff = modeHandoff {
            showPreparedMode(for: handoff.request)
            return
        }
        let dayID = anchor?.dayID ?? dateSelection.selectedDayID
        let row = anchor ?? readingRow
        let targetID = row.flatMap { $0.dayID == dayID ? $0.id : nil } ?? .day(dayID)
        revealedActivityID = nil
        clearReorder()
        dateSelection.requestedDayID = dayID
        let request = TripDemoScrollRequest(rowID: targetID, dayID: dayID)
        if editing {
            browsingRequest = nil
            editingLayout = TripDemoScrollLayout()
            editingBottomPadding = 12
            editingPosition = ScrollPosition(idType: TripDemoRow.ID.self)
            editingRequest = request
        } else {
            browsingRequest = request
        }
        modeHandoff = TripDemoModeHandoff(editing: editing, request: request)
    }

    private func updateEditingBottomPadding() {
        guard let lastDay = itinerary.days.last,
              let frame = editingLayout.frames.days[lastDay.id]
        else { return }
        editingBottomPadding = max(12, editingViewport.height - frame.height)
    }

    /// 先按日期 ID 加载目标组，再用目标行的实测位置对齐。
    private func positionEditor(using proxy: ScrollViewProxy) {
        guard let request = editingLayout.pendingRequest,
              editingLayout.hasMeasuredViewport, editingViewport.height > 0
        else { return }

        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        guard let frame = editingLayout.frames.rows[request.rowID] else {
            if !editingLayout.didRevealDay {
                editingLayout.didRevealDay = true
                withTransaction(transaction) {
                    proxy.scrollTo(TripDemoRow.ID.day(request.dayID), anchor: .top)
                }
            }
            return
        }

        let range = editingLayout.range
        if case .day = request.rowID, range.maximum < frame.minY - 1 { return }
        let target = min(range.maximum, max(0, frame.minY))
        if abs(range.offset - target) < 1 {
            editingLayout.pendingRequest = nil
            dateSelection.readingDayID = request.dayID
            showPreparedMode(for: request)
        } else if editingLayout.requestedOffset != target {
            editingLayout.requestedOffset = target
            withTransaction(transaction) { editingPosition.scrollTo(y: target) }
        }
    }

    private func showPreparedMode(for request: TripDemoScrollRequest) {
        guard let handoff = modeHandoff, handoff.request == request else { return }
        // 切换时立即结束交接，淡变只负责视图的显示和移除。
        dateSelection.requestedDayID = request.dayID
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.16)) {
            isEditing = handoff.editing
            modeHandoff = nil
        }
    }

    private func activityAtPoint(_ point: CGPoint) -> (position: TripDemoActivityPosition, frame: CGRect)? {
        guard editingViewport.contains(point), let origin = editingLayout.contentOrigin,
              let dayIndex = measuredDayIndex(at: point.y - origin.y)
        else { return nil }

        let activities = itinerary.days[dayIndex].activities
        let location = CGPoint(x: point.x - origin.x, y: point.y - origin.y)
        for (index, activity) in activities.enumerated() where revealedActivityID != activity.id {
            if let frame = editingLayout.frames.rows[.activity(activity.id)], frame.contains(location) {
                return (.init(dayIndex: dayIndex, index: index), frame.offsetBy(dx: origin.x, dy: origin.y))
            }
        }
        return nil
    }

    private func handleReorder(_ event: TripDemoCardLongPressGesture.Event, at point: CGPoint) {
        guard isEditing else { return }
        switch event {
        case .began:
            guard reorder == nil, let (source, frame) = activityAtPoint(point) else { return }
            let activity = itinerary.days[source.dayIndex].activities[source.index]
            beginManualScroll()
            // 手势由列表持有，原卡片滚出屏幕后仍能继续拖动。
            editingPosition.scrollTo(y: editingLayout.range.offset)
            withAnimation(reorderAnimation) {
                reorder = TripDemoReorder(source: source, activity: activity, frame: frame, finger: point)
                destination = source
            }
            refreshReorder(announce: false)
            HapticFeedback.play(.tap)
        case .changed:
            guard let reorder, reorder.phase == .dragging, reorder.finger.y != point.y else { return }
            reorder.finger = point
            refreshReorder()
        case .ended, .cancelled:
            guard let reorder, reorder.phase == .dragging else { return }
            finishReorder(reorder, at: point, cancelled: event == .cancelled)
        }
    }

    private func finishReorder(_ reorder: TripDemoReorder, at point: CGPoint, cancelled: Bool) {
        autoScrollEdge = nil
        if !cancelled { reorder.finger = point }
        let target = !cancelled && editingViewport.contains(point) ? dropPosition(for: reorder, at: point.y) : nil
        withAnimation(reorderAnimation) {
            if let target { itinerary.move(from: reorder.source, to: target) }
            destination = nil
            if reduceMotion {
                clearReorder()
            } else {
                reorder.phase = .waitingForLayout
            }
        }
        HapticFeedback.play(target == nil ? .selection : .drop)
    }

    private func settleReorder(on frame: CGRect?) {
        guard let reorder, reorder.phase == .waitingForLayout else { return }
        let floatingY = reorder.finger.y - reorder.grabOffset
        let landingOffset = frame.flatMap { frame in
            editingLayout.contentOrigin.map { frame.minY + $0.y - floatingY }
        }
        let animation = landingOffset == nil ? .easeOut(duration: 0.12) : reorderAnimation
        withAnimation(animation, completionCriteria: .logicallyComplete) {
            reorder.landingOffset = landingOffset
            reorder.phase = .landing
        } completion: {
            if self.reorder === reorder { clearReorder() }
        }
    }

    private func refreshReadingDay() {
        let range = editingLayout.range
        let readingY = range.offset + 20
        let days = itinerary.days
        let frames = editingLayout.frames.days
        let dayID = if range.maximum > 1, range.offset >= range.maximum - 1 {
            days.last?.id
        } else {
            days.last { day in
                frames[day.id].map { $0.minY <= readingY } ?? false
            }?.id ?? days.first { frames[$0.id] != nil }?.id
        }
        if let dayID, dayID != dateSelection.readingDayID {
            dateSelection.readingDayID = dayID
        }
    }

    private func refreshReorder(announce: Bool = true) {
        guard let reorder, reorder.phase == .dragging else { return }
        if let target = dropPosition(for: reorder, at: reorder.finger.y), target != destination {
            withAnimation(announce && !reduceMotion ? .spring(duration: 0.22, bounce: 0.08) : nil) {
                destination = target
            }
            if announce { HapticFeedback.play(.selection) }
        }
        updateAutoScrollEdge()
    }

    private func updateAutoScrollEdge() {
        guard let reorder, reorder.phase == .dragging else { return }
        let range = editingLayout.range
        let edge: VerticalEdge? = if reorder.finger.y < editingViewport.minY + 48, range.offset > 0.5 {
            .top
        } else if reorder.finger.y > editingViewport.maxY - 64, range.maximum - range.offset > 0.5 {
            .bottom
        } else {
            nil
        }
        if edge != autoScrollEdge { autoScrollEdge = edge }
    }

    private func clearReorder() {
        reorder = nil
        destination = nil
        autoScrollEdge = nil
    }

    private func autoScroll(toward edge: VerticalEdge) {
        guard let reorder else { return }
        let threshold = edge == .top ? editingViewport.minY + 48 : editingViewport.maxY - 64
        let speed = min(12, max(2, abs(reorder.finger.y - threshold) / 5))
        let range = editingLayout.range
        editingPosition.scrollTo(y: min(range.maximum, max(0, range.offset + (edge == .top ? -speed : speed))))
    }

    private func measuredDayIndex(at y: CGFloat) -> Int? {
        var lastMeasuredIndex: Int?
        for (index, day) in itinerary.days.enumerated() {
            guard let frame = editingLayout.frames.days[day.id] else { continue }
            if y < frame.maxY { return index }
            lastMeasuredIndex = index
        }
        return lastMeasuredIndex
    }

    private func dropPosition(for reorder: TripDemoReorder, at y: CGFloat) -> TripDemoActivityPosition? {
        guard let origin = editingLayout.contentOrigin else { return nil }
        let screenY = min(editingViewport.maxY - 8, max(editingViewport.minY + 8, y))
        let targetY = screenY - origin.y
        guard let dayIndex = measuredDayIndex(at: targetY) else { return nil }

        let activities = itinerary.days[dayIndex].activities
        let index = activities.firstIndex { activity in
            editingLayout.frames.rows[.activity(activity.id)].map { targetY < $0.midY } ?? false
        } ?? activities.count
        let source = reorder.source
        let isSourceSlot = dayIndex == source.dayIndex && index == source.index + 1
        return .init(dayIndex: dayIndex, index: isSourceSlot ? source.index : index)
    }

    /// 位移只用于让出空位，命中测试仍使用原始布局。
    private func previewOffset(dayIndex: Int, rowIndex: Int) -> CGFloat {
        guard let reorder, let destination else { return 0 }
        let source = reorder.source
        let followsSource = dayIndex > source.dayIndex || (dayIndex == source.dayIndex && rowIndex > source.index)
        let followsDestination = dayIndex > destination.dayIndex
            || (dayIndex == destination.dayIndex && rowIndex >= destination.index)
        let slotHeight = reorder.frame.height + rowSpacing
        return (followsDestination ? slotHeight : 0) - (followsSource ? slotHeight : 0)
    }

    private func moveForAccessibility(_ activityID: String, direction: VerticalEdge) {
        guard isEditing, reorder == nil else { return }
        let days = itinerary.days
        guard let dayIndex = days.firstIndex(where: { day in
            day.activities.contains { $0.id == activityID }
        }), let index = days[dayIndex].activities.firstIndex(where: { $0.id == activityID })
        else { return }

        let source = TripDemoActivityPosition(dayIndex: dayIndex, index: index)
        let sourceDay = days[dayIndex]
        let adjacentIndex = source.index + (direction == .top ? -1 : 1)
        let target: TripDemoActivityPosition
        if sourceDay.activities.indices.contains(adjacentIndex) {
            target = .init(dayIndex: source.dayIndex, index: adjacentIndex + (direction == .bottom ? 1 : 0))
        } else if direction == .top,
                  let previous = days.indices.prefix(source.dayIndex).last(where: { !days[$0].activities.isEmpty }) {
            target = .init(dayIndex: previous, index: days[previous].activities.count - 1)
        } else if direction == .bottom,
                  let next = days.indices.dropFirst(source.dayIndex + 1).first(where: { !days[$0].activities.isEmpty }) {
            target = .init(dayIndex: next, index: 1)
        } else {
            return
        }

        revealedActivityID = nil
        editingPosition.scrollTo(y: editingLayout.range.offset)
        itinerary.move(from: source, to: target)
    }
}

private struct TripDemoModeHandoff: Equatable {
    let editing: Bool
    let request: TripDemoScrollRequest
}

private struct TripDemoScrollRequest: Equatable {
    let rowID: TripDemoRow.ID
    let dayID: Int
    let id = UUID()
}

/// 浏览态只布局可视区域附近的卡片，日期随实际可见的顶部行更新。
private struct TripDemoBrowsingPane<RowView: View>: View {
    let rows: [TripDemoRow]
    let spacing: CGFloat
    let request: TripDemoScrollRequest?
    let onVisibleRowChange: (TripDemoRow, Int) -> Void
    let onPositioned: (TripDemoScrollRequest) -> Void
    let onScrollStart: () -> Void
    let rowView: (TripDemoRow) -> RowView

    @State private var visibleIDs: Set<TripDemoRow.ID> = []
    @State private var isAtBottom = false
    @State private var bottomPadding: CGFloat = 12
    @State private var pendingRequest: TripDemoScrollRequest?
    @State private var correctedTarget = false

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: spacing) {
                    ForEach(rows) { row in
                        rowView(row)
                            .background {
                                if row.id == rows.last.map({ .day($0.dayID) }) {
                                    Color.clear.onGeometryChange(for: CGFloat.self) { geometry in
                                        guard let content = geometry.bounds(of: .named(TripDemoScrollSpace.content)),
                                              let viewport = geometry.bounds(of: .named(TripDemoScrollSpace.viewport))
                                        else { return 12 }
                                        return max(12, viewport.height - content.maxY)
                                    } action: { bottomPadding = $0 }
                                }
                                if row.id == pendingRequest?.rowID {
                                    Color.clear.onGeometryChange(for: CGFloat.self) { geometry in
                                        geometry.frame(in: .named(TripDemoScrollSpace.viewport)).minY
                                    } action: { y in
                                        alignTarget(row.id, at: y, using: proxy)
                                    }
                                }
                            }
                    }
                }
                .scrollTargetLayout()
                .padding(.horizontal, 24)
                .coordinateSpace(.named(TripDemoScrollSpace.content))
                .padding(.bottom, bottomPadding)
            }
            .coordinateSpace(.named(TripDemoScrollSpace.viewport))
            .onChange(of: request, initial: true) { _, request in
                pendingRequest = request
                correctedTarget = false
                if let request { jump(to: request.rowID, using: proxy) }
            }
            .onChange(of: bottomPadding) {
                if let pendingRequest { jump(to: pendingRequest.rowID, using: proxy) }
            }
        }
        .onScrollTargetVisibilityChange(idType: TripDemoRow.ID.self, threshold: 0.01) { ids in
            visibleIDs = Set(ids)
            reportVisibleRows()
        }
        .onScrollGeometryChange(for: Bool.self) { geometry in
            let bottom = geometry.contentSize.height + geometry.contentInsets.bottom - geometry.containerSize.height
            return bottom > 1 && geometry.contentOffset.y >= bottom - 1
        } action: { _, atBottom in
            isAtBottom = atBottom
            reportVisibleRows()
        }
        .onScrollPhaseChange { _, phase in
            if phase == .interacting {
                pendingRequest = nil
                onScrollStart()
            }
        }
        .clipped()
    }

    private func reportVisibleRows() {
        guard let row = rows.first(where: { visibleIDs.contains($0.id) }) else { return }
        let dayID = isAtBottom ? rows.last?.dayID ?? row.dayID : row.dayID
        onVisibleRowChange(row, dayID)
    }

    private func alignTarget(_ rowID: TripDemoRow.ID, at y: CGFloat, using proxy: ScrollViewProxy) {
        guard let request = pendingRequest, request.rowID == rowID else { return }
        let isClamped = if case .activity = rowID {
            isAtBottom && visibleIDs.contains(rowID) && y >= 0
        } else {
            false
        }
        if abs(y) < 1 || isClamped {
            pendingRequest = nil
            onPositioned(request)
        } else if !correctedTarget {
            // LazyVStack 定位远处的行时会先估算高度，实际布局后再对齐一次。
            correctedTarget = true
            jump(to: rowID, using: proxy)
        }
    }

    private func jump(to rowID: TripDemoRow.ID, using proxy: ScrollViewProxy) {
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) { proxy.scrollTo(rowID, anchor: .top) }
    }
}

private nonisolated struct TripDemoScrollRange: Equatable {
    var offset: CGFloat = 0
    var maximum: CGFloat = 0
}

private nonisolated enum TripDemoScrollSpace {
    case content
    case viewport
}

/// 内容坐标和滚动偏移用于手势计算。视图只观察日期与落点的变化。
private final class TripDemoScrollLayout {
    var frames = TripDemoRowFrames()
    var contentOrigin: CGPoint?
    var range = TripDemoScrollRange()
    var hasMeasuredViewport = false
    var pendingRequest: TripDemoScrollRequest?
    var didRevealDay = false
    var requestedOffset: CGFloat?
}

private nonisolated struct TripDemoRowFrames: PreferenceKey, Equatable {
    var rows: [TripDemoRow.ID: CGRect] = [:]
    var days: [Int: CGRect] = [:]
    var landing: CGRect?

    static let defaultValue = Self()

    static func reduce(value: inout Self, nextValue: () -> Self) {
        let next = nextValue()
        value.rows.merge(next.rows) { _, current in current }
        value.days.merge(next.days) { _, current in current }
        value.landing = next.landing ?? value.landing
    }
}

#Preview {
    NavigationStack {
        TripDetailDemo()
            .navigationTitle("TripDetail")
            .navigationBarTitleDisplayMode(.inline)
    }
}
