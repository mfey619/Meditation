import SwiftUI

enum RatingCategory: String, CaseIterable, Identifiable {
    case calm = "Gelassenheit"
    case joy = "Freude"
    case focus = "Konzentration"

    var id: String { rawValue }

    var keyPath: ReferenceWritableKeyPath<MeditationSession, Int?> {
        switch self {
        case .calm: return \.calm
        case .joy: return \.joy
        case .focus: return \.focus
        }
    }

    var symbol: String {
        switch self {
        case .calm: return "leaf"
        case .joy: return "sun.max"
        case .focus: return "scope"
        }
    }

    var color: Color {
        switch self {
        case .calm: return Color(red: 0.42, green: 0.53, blue: 0.40)   // Salbeigrün
        case .joy: return Color(red: 0.84, green: 0.62, blue: 0.18)    // Ocker
        case .focus: return Color(red: 0.79, green: 0.39, blue: 0.26)  // Terrakotta
        }
    }
}

extension MeditationSession {
    var hasRating: Bool {
        RatingCategory.allCases.contains { self[keyPath: $0.keyPath] != nil }
    }

    /// z. B. „Gelassenheit 7 · Freude 5 · Konzentration 8“ – `nil`, wenn nichts bewertet wurde.
    var ratingSummary: String? {
        let parts = RatingCategory.allCases.compactMap { category in
            self[keyPath: category.keyPath].map { "\(category.rawValue) \($0)" }
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

/// Drei Schieberegler (1–10). Ein unberührter Regler bleibt „nicht bewertet“.
struct RatingEditor: View {
    let session: MeditationSession

    var body: some View {
        VStack(spacing: 12) {
            ForEach(RatingCategory.allCases) { category in
                let value = session[keyPath: category.keyPath]
                VStack(spacing: 0) {
                    HStack {
                        Label(category.rawValue, systemImage: category.symbol)
                            .font(.subheadline)
                        Spacer()
                        Text(value.map { "\($0)" } ?? "–")
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(value == nil ? .secondary : .primary)
                    }
                    Slider(
                        value: Binding(
                            get: { Double(session[keyPath: category.keyPath] ?? 5) },
                            set: { session[keyPath: category.keyPath] = Int($0.rounded()) }
                        ),
                        in: 1...10,
                        step: 1
                    ) { editing in
                        // Antippen ohne Verschieben übernimmt den Mittelwert.
                        if editing, session[keyPath: category.keyPath] == nil {
                            session[keyPath: category.keyPath] = 5
                        }
                    }
                    .tint(value == nil ? Color.secondary.opacity(0.35) : category.color)
                    .accessibilityLabel(category.rawValue)
                    .accessibilityValue(value.map { "\($0) von 10" } ?? "nicht bewertet")
                }
            }
        }
    }
}

/// Bewertung einer gespeicherten Sitzung ansehen, ändern oder entfernen.
struct SessionDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let session: MeditationSession

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(session.startDate.formatted(.dateTime.weekday(.wide).day().month(.wide).year()))
                        .font(.headline)
                    Text("\(session.startDate.formatted(date: .omitted, time: .shortened)) · \(formatDuration(session.duration))")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                RatingEditor(session: session)
                    .padding(14)
                    .background(Color("Card"), in: RoundedRectangle(cornerRadius: 14))
                if session.hasRating {
                    Button("Bewertung entfernen", role: .destructive) {
                        RatingCategory.allCases.forEach { session[keyPath: $0.keyPath] = nil }
                    }
                    .font(.subheadline)
                }
                Spacer()
            }
            .padding()
            .background(Color("Background"))
            .navigationTitle("Wie war es?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") {
                        try? context.save()
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
