import Foundation

struct DayStat {
    var seconds: TimeInterval = 0
    var count = 0
}

enum ChartRange: String, CaseIterable, Identifiable {
    case week = "7 Tage"
    case month = "30 Tage"
    case year = "12 Monate"
    var id: String { rawValue }
}

struct ChartBucket: Identifiable {
    let date: Date
    let seconds: TimeInterval
    let count: Int
    var id: Date { date }
    var minutes: Double { seconds / 60 }
}

/// Auswertung aller Sitzungen nach Kalendertagen.
struct Stats {
    let byDay: [Date: DayStat]
    let totalSeconds: TimeInterval
    let totalCount: Int
    private let sessions: [MeditationSession]
    private let calendar: Calendar

    init(sessions: [MeditationSession], calendar: Calendar = .current) {
        var byDay: [Date: DayStat] = [:]
        for session in sessions {
            let day = calendar.startOfDay(for: session.startDate)
            byDay[day, default: DayStat()].seconds += session.duration
            byDay[day, default: DayStat()].count += 1
        }
        self.byDay = byDay
        self.calendar = calendar
        self.sessions = sessions
        totalSeconds = sessions.reduce(0) { $0 + $1.duration }
        totalCount = sessions.count
    }

    var activeDays: Int { byDay.count }
    var averageSeconds: TimeInterval { totalCount == 0 ? 0 : totalSeconds / Double(totalCount) }
    var maxDaySeconds: TimeInterval { byDay.values.map(\.seconds).max() ?? 0 }

    /// Aufeinanderfolgende Tage bis heute (bzw. gestern, falls heute noch nicht meditiert wurde).
    func currentStreak(today: Date = Date()) -> Int {
        var day = calendar.startOfDay(for: today)
        if byDay[day] == nil { day = calendar.date(byAdding: .day, value: -1, to: day)! }
        var streak = 0
        while byDay[day] != nil {
            streak += 1
            day = calendar.date(byAdding: .day, value: -1, to: day)!
        }
        return streak
    }

    var longestStreak: Int {
        var longest = 0, run = 0
        var previous: Date?
        for day in byDay.keys.sorted() {
            if let previous, calendar.date(byAdding: .day, value: 1, to: previous) == day {
                run += 1
            } else {
                run = 1
            }
            longest = max(longest, run)
            previous = day
        }
        return longest
    }

    func buckets(for range: ChartRange, today: Date = Date()) -> [ChartBucket] {
        let start = calendar.startOfDay(for: today)
        switch range {
        case .week, .month:
            let days = range == .week ? 7 : 30
            return (0..<days).reversed().map { back in
                let day = calendar.date(byAdding: .day, value: -back, to: start)!
                let stat = byDay[day] ?? DayStat()
                return ChartBucket(date: day, seconds: stat.seconds, count: stat.count)
            }
        case .year:
            let thisMonth = calendar.dateInterval(of: .month, for: start)!.start
            return (0..<12).reversed().map { back in
                let month = calendar.date(byAdding: .month, value: -back, to: thisMonth)!
                let stats = byDay.filter { calendar.isDate($0.key, equalTo: month, toGranularity: .month) }.values
                return ChartBucket(date: month, seconds: stats.reduce(0) { $0 + $1.seconds },
                                   count: stats.reduce(0) { $0 + $1.count })
            }
        }
    }

    /// Durchschnittliche Bewertung je Kategorie pro Tag (bzw. pro Monat in der Jahresansicht).
    func ratingPoints(for range: ChartRange, today: Date = Date()) -> [RatingPoint] {
        let unit: Calendar.Component = range == .year ? .month : .day
        return buckets(for: range, today: today).flatMap { bucket -> [RatingPoint] in
            let inBucket = sessions.filter { calendar.isDate($0.startDate, equalTo: bucket.date, toGranularity: unit) }
            return RatingCategory.allCases.compactMap { category in
                let values = inBucket.compactMap { $0[keyPath: category.keyPath] }
                guard !values.isEmpty else { return nil }
                return RatingPoint(date: bucket.date, category: category,
                                   value: Double(values.reduce(0, +)) / Double(values.count))
            }
        }
    }

    /// Durchschnitt einer Kategorie über alle bewerteten Sitzungen des Zeitraums.
    func ratingAverage(_ category: RatingCategory, for range: ChartRange, today: Date = Date()) -> Double? {
        guard let start = buckets(for: range, today: today).first?.date else { return nil }
        let values = sessions.filter { $0.startDate >= start }.compactMap { $0[keyPath: category.keyPath] }
        return values.isEmpty ? nil : Double(values.reduce(0, +)) / Double(values.count)
    }
}

struct RatingPoint: Identifiable {
    let date: Date
    let category: RatingCategory
    let value: Double
    var id: String { "\(category.rawValue)-\(date.timeIntervalSince1970)" }
}
