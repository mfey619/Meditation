import Foundation
import SwiftData

@Model
final class MeditationSession {
    var startDate: Date
    /// Meditierte Zeit in Sekunden.
    var duration: TimeInterval
    /// Freiwillige Bewertung von 1 bis 10; `nil` = nicht bewertet.
    var calm: Int?
    var joy: Int?
    var focus: Int?

    init(startDate: Date, duration: TimeInterval) {
        self.startDate = startDate
        self.duration = duration
    }
}

func formatDuration(_ seconds: TimeInterval) -> String {
    let total = Int(seconds.rounded())
    if total < 60 { return "\(total) Sek." }
    let minutes = (total + 30) / 60
    let hours = minutes / 60
    if hours == 0 { return "\(minutes) Min." }
    return minutes % 60 == 0 ? "\(hours) Std." : "\(hours) Std. \(minutes % 60) Min."
}

func sessionCountText(_ count: Int) -> String {
    count == 1 ? "1 Sitzung" : "\(count) Sitzungen"
}
