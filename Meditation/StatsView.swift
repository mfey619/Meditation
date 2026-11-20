import Charts
import SwiftData
import SwiftUI

struct StatsView: View {
    @Query(sort: \MeditationSession.startDate) private var sessions: [MeditationSession]
    @State private var range: ChartRange = .week
    @State private var month = Date()
    @State private var selectedDay = Calendar.current.startOfDay(for: Date())

    private let calendar = Calendar.current

    var body: some View {
        let stats = Stats(sessions: sessions)
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    summary(stats)
                    chartCard(stats)
                    ratingCard(stats)
                    calendarCard(stats)
                }
                .padding()
            }
            .background(Color("Background"))
            .navigationTitle("Statistik")
        }
    }

    // MARK: - Kennzahlen

    private func summary(_ stats: Stats) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
            tile("Aktuelle Serie", dayCount(stats.currentStreak()), "flame.fill", .orange)
            tile("Längste Serie", dayCount(stats.longestStreak), "trophy.fill", .yellow)
            tile("Gesamtzeit", formatDuration(stats.totalSeconds), "clock.fill", .accentColor)
            tile("Sitzungen", "\(stats.totalCount)", "figure.mind.and.body", .accentColor)
            tile("Ø pro Sitzung", formatDuration(stats.averageSeconds), "timer", .accentColor)
            tile("Tage mit Meditation", "\(stats.activeDays)", "calendar", .accentColor)
        }
    }

    private func dayCount(_ days: Int) -> String {
        days == 1 ? "1 Tag" : "\(days) Tage"
    }

    private func tile(_ title: String, _ value: String, _ symbol: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: symbol)
                .font(.caption)
                .foregroundStyle(.secondary)
                .labelStyle(TintedIconLabel(color: color))
            Text(value)
                .font(.title2.weight(.semibold))
                .minimumScaleFactor(0.6)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color("Card"), in: RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - Diagramm

    private func chartCard(_ stats: Stats) -> some View {
        let buckets = stats.buckets(for: range)
        let seconds = buckets.reduce(0) { $0 + $1.seconds }
        let count = buckets.reduce(0) { $0 + $1.count }
        return VStack(alignment: .leading, spacing: 12) {
            Picker("Zeitraum", selection: $range) {
                ForEach(ChartRange.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            VStack(alignment: .leading, spacing: 2) {
                Text(formatDuration(seconds)).font(.title3.weight(.semibold))
                Text("\(sessionCountText(count)) · Minuten pro \(range == .year ? "Monat" : "Tag")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Chart(buckets) { bucket in
                BarMark(x: .value("Datum", bucket.date, unit: range == .year ? .month : .day),
                        y: .value("Minuten", bucket.minutes))
                    .foregroundStyle(Color.accentColor)
                    .cornerRadius(3)
                    .annotation(position: .top, spacing: 2) {
                        if range == .week, bucket.count > 0 {
                            Text("\(bucket.count)×").font(.caption2).foregroundStyle(.secondary)
                        }
                    }
            }
            .chartXAxis {
                switch range {
                case .week:
                    AxisMarks(values: .stride(by: .day)) { _ in
                        AxisValueLabel(format: .dateTime.weekday(.abbreviated), centered: true)
                    }
                case .month:
                    AxisMarks(values: .stride(by: .day, count: 7)) { _ in
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.day().month(.defaultDigits))
                    }
                case .year:
                    AxisMarks(values: .stride(by: .month)) { _ in
                        AxisValueLabel(format: .dateTime.month(.narrow), centered: true)
                    }
                }
            }
            .frame(height: 180)
            if range == .week {
                Text("Die Zahl über den Balken zeigt die Sitzungen des Tages.")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(14)
        .background(Color("Card"), in: RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - Befinden

    private func ratingCard(_ stats: Stats) -> some View {
        let points = stats.ratingPoints(for: range)
        let dates = stats.buckets(for: range).map(\.date)
        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Befinden").font(.title3.weight(.semibold))
                Text("Durchschnittliche Bewertung pro \(range == .year ? "Monat" : "Tag") · \(range.rawValue)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if points.isEmpty {
                Text("Noch keine Bewertungen in diesem Zeitraum.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 70)
            } else {
                HStack(spacing: 12) {
                    ForEach(RatingCategory.allCases) { category in
                        HStack(spacing: 4) {
                            Circle().fill(category.color).frame(width: 8, height: 8)
                            Text(category.rawValue).foregroundStyle(.secondary)
                            Text(stats.ratingAverage(category, for: range)
                                .map { $0.formatted(.number.precision(.fractionLength(1))) } ?? "–")
                                .fontWeight(.semibold)
                        }
                    }
                }
                .font(.caption)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                Chart(points) { point in
                    LineMark(x: .value("Datum", point.date), y: .value("Bewertung", point.value))
                        .foregroundStyle(by: .value("Kategorie", point.category.rawValue))
                        .interpolationMethod(.monotone)
                    PointMark(x: .value("Datum", point.date), y: .value("Bewertung", point.value))
                        .foregroundStyle(by: .value("Kategorie", point.category.rawValue))
                        .symbolSize(22)
                }
                .chartForegroundStyleScale(domain: RatingCategory.allCases.map(\.rawValue),
                                           range: RatingCategory.allCases.map(\.color))
                .chartLegend(.hidden)
                .chartYScale(domain: 1...10)
                .chartYAxis { AxisMarks(values: [1, 4, 7, 10]) }
                .chartXScale(domain: (dates.first ?? Date())...(dates.last ?? Date()))
                .frame(height: 160)
            }
        }
        .padding(14)
        .background(Color("Card"), in: RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - Kalender

    private func calendarCard(_ stats: Stats) -> some View {
        let first = calendar.dateInterval(of: .month, for: month)!.start
        let dayCount = calendar.range(of: .day, in: .month, for: first)!.count
        let lead = (calendar.component(.weekday, from: first) - calendar.firstWeekday + 7) % 7
        let cells: [Date?] = Array(repeating: nil, count: lead)
            + (0..<dayCount).map { calendar.date(byAdding: .day, value: $0, to: first) }
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let weekdays = (0..<7).map { symbols[($0 + calendar.firstWeekday - 1) % 7] }
        let isCurrentMonth = calendar.isDate(month, equalTo: Date(), toGranularity: .month)

        return VStack(spacing: 12) {
            HStack {
                Button { shiftMonth(-1) } label: { Image(systemName: "chevron.left") }
                    .accessibilityLabel("Vorheriger Monat")
                Spacer()
                Text(first.formatted(.dateTime.month(.wide).year())).font(.headline)
                Spacer()
                Button { shiftMonth(1) } label: { Image(systemName: "chevron.right") }
                    .disabled(isCurrentMonth)
                    .accessibilityLabel("Nächster Monat")
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 6) {
                ForEach(0..<7, id: \.self) { index in
                    Text(weekdays[index]).font(.caption2).foregroundStyle(.secondary)
                }
                ForEach(Array(cells.enumerated()), id: \.offset) { _, day in
                    if let day {
                        dayCell(day, stat: stats.byDay[day], maxSeconds: stats.maxDaySeconds)
                    } else {
                        Color.clear.frame(height: 38)
                    }
                }
            }
            Divider()
            dayDetail(stats)
        }
        .padding(14)
        .background(Color("Card"), in: RoundedRectangle(cornerRadius: 14))
    }

    private func shiftMonth(_ delta: Int) {
        if let shifted = calendar.date(byAdding: .month, value: delta, to: month) {
            withAnimation { month = shifted }
        }
    }

    private func dayCell(_ day: Date, stat: DayStat?, maxSeconds: TimeInterval) -> some View {
        let intensity = stat.map { 0.3 + 0.7 * min(1, $0.seconds / max(maxSeconds, 1)) } ?? 0
        let isSelected = calendar.isDate(day, inSameDayAs: selectedDay)
        return Button {
            selectedDay = day
        } label: {
            Text("\(calendar.component(.day, from: day))")
                .font(.callout)
                .fontWeight(calendar.isDateInToday(day) ? .bold : .regular)
                .foregroundStyle(intensity > 0.55 ? Color.white : Color.primary)
                .frame(maxWidth: .infinity)
                .frame(height: 38)
                .background(Color.accentColor.opacity(intensity), in: RoundedRectangle(cornerRadius: 9))
                .overlay {
                    RoundedRectangle(cornerRadius: 9)
                        .strokeBorder(Color.primary, lineWidth: isSelected ? 2 : 0)
                }
        }
        .buttonStyle(.plain)
        .disabled(day > Date())
        .opacity(day > Date() ? 0.35 : 1)
        .accessibilityLabel(day.formatted(date: .long, time: .omitted)
            + (stat.map { ", \(formatDuration($0.seconds)), \(sessionCountText($0.count))" } ?? ", keine Meditation"))
    }

    private func dayDetail(_ stats: Stats) -> some View {
        let daySessions = sessions.filter { calendar.isDate($0.startDate, inSameDayAs: selectedDay) }
        return VStack(alignment: .leading, spacing: 8) {
            Text(selectedDay.formatted(.dateTime.weekday(.wide).day().month(.wide).year()))
                .font(.subheadline.weight(.semibold))
            if let stat = stats.byDay[selectedDay] {
                Text("\(formatDuration(stat.seconds)) in \(sessionCountText(stat.count))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                ForEach(daySessions) { session in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(session.startDate.formatted(date: .omitted, time: .shortened))
                            Spacer()
                            Text(formatDuration(session.duration)).foregroundStyle(.secondary)
                        }
                        .font(.subheadline)
                        .monospacedDigit()
                        if let summary = session.ratingSummary {
                            Text(summary).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            } else {
                Text("Keine Meditation an diesem Tag")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct TintedIconLabel: LabelStyle {
    let color: Color
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 5) {
            configuration.icon.foregroundStyle(color)
            configuration.title
        }
    }
}
