import Foundation

enum TripDemoSwipeAction: String, Identifiable {
    case replace = "Replace"
    case delete = "Delete"
    case duplicate = "Duplicate"
    case editTime = "Edit time"

    var id: Self { self }
}

struct TripDemoActivity: Identifiable {
    enum Category: String {
        case sight = "Sight"
        case food = "Food"
        case walk = "Walk"
        case stay = "Stay"

        var swipeActions: [TripDemoSwipeAction] {
            switch self {
            case .walk: [.delete, .editTime]
            case .stay: [.replace, .delete, .duplicate]
            case .sight, .food: [.replace, .delete, .duplicate, .editTime]
            }
        }
    }

    let id: String
    var time: Date
    var title: String
    var location: String
    let category: Category
}

struct TripDemoDay: Identifiable {
    let id: Int
    let date: Date
    var activities: [TripDemoActivity]
}

/// 日期标题也是固定行。卡片 ID 随卡片跨日移动。
enum TripDemoRow: Identifiable {
    nonisolated enum ID: Hashable, Sendable {
        case day(Int)
        case activity(String)
    }

    case day(TripDemoDay)
    case activity(dayID: Int, TripDemoActivity)

    var id: ID {
        switch self {
        case .day(let day): .day(day.id)
        case .activity(_, let activity): .activity(activity.id)
        }
    }

    var dayID: Int {
        switch self {
        case .day(let day): day.id
        case .activity(let dayID, _): dayID
        }
    }
}

struct TripDemoActivityPosition: Equatable {
    let dayIndex: Int
    let index: Int
}

/// 日期分组是唯一数据源，浏览列表按这一份数据展平显示。
struct TripDemoItinerary {
    private(set) var days: [TripDemoDay]

    var rows: [TripDemoRow] {
        days.flatMap { day in
            [.day(day)] + day.activities.map { .activity(dayID: day.id, $0) }
        }
    }

    /// 目标索引按移动前的日期分组计算。
    mutating func move(from source: TripDemoActivityPosition, to destination: TripDemoActivityPosition) {
        let sameDay = source.dayIndex == destination.dayIndex
        let index = destination.index - (sameDay && source.index < destination.index ? 1 : 0)
        guard !sameDay || source.index != index else { return }

        let activity = days[source.dayIndex].activities.remove(at: source.index)
        days[destination.dayIndex].activities.insert(activity, at: index)
    }
}

extension TripDemoItinerary {
    static let sample = TripDemoItinerary(days: [
        day(1, [
            ("09:00", "Fushimi Inari Shrine", "Fushimi, Kyoto", .sight),
            ("10:30", "Tōfuku-ji Temple", "Higashiyama, Kyoto", .sight),
            ("12:00", "Lunch at Nishiki Market", "Nakagyō, Kyoto", .food),
            ("14:00", "Walk along the Kamo River", "Central Kyoto", .walk),
            ("16:30", "Yasaka Shrine", "Gion, Kyoto", .sight),
            ("18:00", "Dinner in Ponto-chō", "Nakagyō, Kyoto", .food)
        ]),
        day(2, [
            ("08:30", "Arashiyama Bamboo Grove", "Arashiyama, Kyoto", .walk),
            ("10:00", "Tenryū-ji Garden", "Arashiyama, Kyoto", .sight),
            ("11:30", "Soba by the River", "Sagano, Kyoto", .food),
            ("13:30", "Togetsukyō Bridge", "Arashiyama, Kyoto", .walk),
            ("16:00", "Kinkaku-ji", "Kita, Kyoto", .sight),
            ("18:30", "Check in to the Ryokan", "Central Kyoto", .stay)
        ]),
        day(3, [
            ("09:00", "Osaka Castle", "Chūō, Osaka", .sight),
            ("10:45", "Nakanoshima Park", "Kita, Osaka", .walk),
            ("12:00", "Lunch at Kuromon Market", "Nippombashi, Osaka", .food),
            ("14:30", "Umeda Sky Building", "Umeda, Osaka", .sight),
            ("16:00", "Walk around Namba", "Chūō, Osaka", .walk),
            ("18:00", "Dinner in Dōtonbori", "Namba, Osaka", .food)
        ]),
        day(4, [
            ("08:30", "Shinsekai", "Naniwa, Osaka", .walk),
            ("10:00", "Shitennō-ji Temple", "Tennoji, Osaka", .sight),
            ("11:30", "Lunch in Tennoji", "Tennoji, Osaka", .food),
            ("14:00", "Osaka Museum of History", "Chūō, Osaka", .sight),
            ("16:00", "Coffee in Kitahama", "Kitahama, Osaka", .food),
            ("18:30", "Check in near Umeda", "Umeda, Osaka", .stay)
        ]),
        day(5, [
            ("09:00", "Walk through Nara Park", "Nara", .walk),
            ("10:30", "Tōdai-ji Temple", "Nara", .sight),
            ("12:30", "Lunch in Naramachi", "Naramachi, Nara", .food),
            ("15:00", "Kasuga Taisha", "Nara", .sight)
        ]),
        day(6, [
            ("09:30", "Kobe Harborland", "Chūō, Kobe", .walk),
            ("11:00", "Meriken Park", "Chūō, Kobe", .walk),
            ("12:30", "Lunch in Nankinmachi", "Motomachi, Kobe", .food),
            ("17:30", "Check in near Sannomiya", "Sannomiya, Kobe", .stay)
        ]),
        day(7, [
            ("09:00", "Himeji Castle", "Himeji", .sight),
            ("11:30", "Kōko-en Garden", "Himeji", .walk),
            ("13:00", "Lunch near the Castle", "Himeji", .food),
            ("15:30", "Himeji City Museum of Art", "Himeji", .sight)
        ]),
        day(8, [
            ("09:30", "Okayama Castle", "Kita, Okayama", .sight),
            ("11:00", "Kōrakuen Garden", "Kita, Okayama", .walk),
            ("13:00", "Lunch in Omotechō", "Kita, Okayama", .food),
            ("18:00", "Check in near Okayama Station", "Kita, Okayama", .stay)
        ]),
        day(9, [
            ("09:00", "Kurashiki Canal Walk", "Bikan District, Kurashiki", .walk),
            ("10:30", "Ōhara Museum of Art", "Kurashiki", .sight),
            ("12:30", "Lunch by the Canal", "Bikan District, Kurashiki", .food),
            ("15:00", "Coffee near Ivy Square", "Kurashiki", .food)
        ]),
        day(10, [
            ("09:00", "Shukkeien Garden", "Naka, Hiroshima", .walk),
            ("10:30", "Hiroshima Castle", "Naka, Hiroshima", .sight),
            ("12:30", "Okonomiyaki Lunch", "Naka, Hiroshima", .food),
            ("15:00", "Hiroshima Peace Memorial Park", "Naka, Hiroshima", .sight)
        ])
    ])

    private static func day(
        _ id: Int,
        _ stops: [(time: String, title: String, location: String, category: TripDemoActivity.Category)]
    ) -> TripDemoDay {
        let calendar = Calendar(identifier: .gregorian)
        let date = calendar.date(from: DateComponents(year: 2027, month: 4, day: 9 + id))!
        let activities = stops.enumerated().map { index, stop in
            let time = stop.time.split(separator: ":").compactMap { Int($0) }
            let visitTime = calendar.date(bySettingHour: time[0], minute: time[1], second: 0, of: date)!
            return TripDemoActivity(
                id: "\(id)-\(index)",
                time: visitTime,
                title: stop.title,
                location: stop.location,
                category: stop.category
            )
        }
        return TripDemoDay(id: id, date: date, activities: activities)
    }
}
