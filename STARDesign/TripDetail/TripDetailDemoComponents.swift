import STARUI
import SwiftUI

/// 日期变化由日期栏观察，滚动回调只在跨日时更新高亮。
@MainActor
@Observable
final class TripDemoDateSelection {
    var requestedDayID: Int?
    var readingDayID = 1
    @ObservationIgnored var browsingRowID: TripDemoRow.ID?

    var selectedDayID: Int { requestedDayID ?? readingDayID }
}

/// 顶部日期可独立横向浏览，卡片滚动时将选中的日期移入视野。
struct TripDemoDateStrip: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let days: [TripDemoDay]
    let selection: TripDemoDateSelection
    let onSelect: (Int) -> Void

    private var selectedDayID: Int { selection.selectedDayID }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(days) { day in
                        dateButton(for: day)
                            .id(day.id)
                    }
                }
                .padding(.horizontal, 20)
            }
            .scrollIndicators(.hidden)
            .onChange(of: selectedDayID) { _, dayID in
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
                    proxy.scrollTo(dayID, anchor: .center)
                }
            }
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Itinerary dates")
    }

    private func dateButton(for day: TripDemoDay) -> some View {
        let isSelected = day.id == selectedDayID

        return Button {
            if !isSelected { HapticFeedback.play(.selection) }
            onSelect(day.id)
        } label: {
            Text(day.date, format: .dateTime.month(.abbreviated).day())
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isSelected ? Color(uiColor: .systemBackground) : Color.primary)
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .background {
                    Capsule().fill(isSelected ? Color.primary : Color(uiColor: .secondarySystemGroupedBackground))
                }
                .fixedSize(horizontal: true, vertical: false)
                .animation(nil, value: isSelected)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct TripDemoDayHeader: View {
    let day: TripDemoDay

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(day.date, format: .dateTime.weekday(.wide).month(.wide).day())
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            if day.activities.isEmpty {
                Text("Nothing scheduled for this day")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 16)
        .padding(.bottom, 8)
    }
}

/// 浏览用大色块封面，编辑用同色小缩略块，便于同时看到更多卡片。
struct TripDemoActivityCard: View {
    let activity: TripDemoActivity
    let isEditing: Bool

    var body: some View {
        Group {
            if isEditing {
                HStack(spacing: 12) {
                    colorBlock
                        .frame(width: 50, height: 50)
                        .clipShape(.rect(cornerRadius: 12))
                    details
                }
                .padding(12)
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    colorBlock.frame(height: 112)
                    details.padding(16)
                }
            }
        }
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
        .clipShape(.rect(cornerRadius: 18))
        .accessibilityElement(children: .combine)
    }

    private var colorBlock: some View {
        categoryColor.opacity(0.25)
            .accessibilityHidden(true)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 6) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    time
                    Spacer(minLength: 0)
                    category
                }
                VStack(alignment: .leading, spacing: 4) {
                    time
                    category
                }
            }
            .font(.caption.weight(.semibold))

            Text(activity.title)
                .font(.headline)

            Text(activity.location)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var time: some View {
        Text(activity.time, format: .dateTime.hour().minute())
            .monospacedDigit()
            .fixedSize(horizontal: true, vertical: false)
    }

    private var category: some View {
        Text(LocalizedStringKey(activity.category.rawValue))
            .foregroundStyle(categoryColor)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(categoryColor.opacity(0.12), in: Capsule())
            .fixedSize(horizontal: true, vertical: false)
    }

    private var categoryColor: Color {
        switch activity.category {
        case .sight: .purple
        case .food: .pink
        case .walk: .teal
        case .stay: .indigo
        }
    }
}
