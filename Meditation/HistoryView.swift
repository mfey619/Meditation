import SwiftData
import SwiftUI

struct HistoryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \MeditationSession.startDate, order: .reverse) private var sessions: [MeditationSession]
    @State private var showAdd = false
    @State private var editing: MeditationSession?

    var body: some View {
        let grouped = Dictionary(grouping: sessions) { Calendar.current.startOfDay(for: $0.startDate) }
        let days = grouped.keys.sorted(by: >)
        NavigationStack {
            Group {
                if sessions.isEmpty {
                    ContentUnavailableView("Noch keine Sitzungen", systemImage: "leaf",
                                           description: Text("Abgeschlossene Meditationen erscheinen hier."))
                } else {
                    List {
                        ForEach(days, id: \.self) { day in
                            let items = grouped[day] ?? []
                            Section {
                                ForEach(items) { session in
                                    Button {
                                        editing = session
                                    } label: {
                                        VStack(alignment: .leading, spacing: 3) {
                                            HStack {
                                                Text(session.startDate.formatted(date: .omitted, time: .shortened))
                                                Spacer()
                                                Text(formatDuration(session.duration)).foregroundStyle(.secondary)
                                            }
                                            .monospacedDigit()
                                            Text(session.ratingSummary ?? "Noch nicht bewertet")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    .foregroundStyle(.primary)
                                    .listRowBackground(Color("Card"))
                                }
                                .onDelete { offsets in
                                    offsets.map { items[$0] }.forEach(context.delete)
                                    try? context.save()
                                }
                            } header: {
                                HStack {
                                    Text(day.formatted(.dateTime.weekday(.wide).day().month(.wide).year()))
                                    Spacer()
                                    if items.count > 1 {
                                        Text(formatDuration(items.reduce(0) { $0 + $1.duration }))
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color("Background"))
            .navigationTitle("Verlauf")
            .toolbar {
                Button { showAdd = true } label: { Image(systemName: "plus") }
                    .accessibilityLabel("Sitzung nachtragen")
            }
            .sheet(isPresented: $showAdd) { AddSessionView() }
            .sheet(item: $editing) { SessionDetailView(session: $0) }
        }
    }
}

/// Sitzung von Hand nachtragen (z. B. wenn ohne App meditiert wurde).
struct AddSessionView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var start = Date().addingTimeInterval(-20 * 60)
    @State private var minutes = 20

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("Beginn", selection: $start, in: ...Date())
                Stepper("Dauer: \(minutes) Min.", value: $minutes, in: 1...600)
            }
            .navigationTitle("Sitzung nachtragen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Sichern") {
                        context.insert(MeditationSession(startDate: start, duration: TimeInterval(minutes * 60)))
                        try? context.save()
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
