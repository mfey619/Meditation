import SwiftData
import SwiftUI

@main
struct MeditationApp: App {
    private let container: ModelContainer
    @State private var timer: TimerModel

    init() {
        let container = try! ModelContainer(for: MeditationSession.self)
        self.container = container
        GongNotifications.install()
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-seedDemo") {
            DemoData.seedIfEmpty(container.mainContext)
        }
        if ProcessInfo.processInfo.arguments.contains("-seedRatings") {
            DemoData.fillRatings(container.mainContext)
        }
        #endif
        _timer = State(initialValue: TimerModel(context: container.mainContext))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(timer)
        }
        .modelContainer(container)
    }
}

struct ContentView: View {
    @Environment(TimerModel.self) private var timer
    @Environment(\.scenePhase) private var scenePhase
    @State private var showQuote = true
    @State private var quoteDay = Calendar.current.startOfDay(for: Date())

    var body: some View {
        ZStack {
            TabView {
                TimerView()
                    .tabItem { Label("Meditieren", systemImage: "figure.mind.and.body") }
                StatsView()
                    .tabItem { Label("Statistik", systemImage: "chart.bar.fill") }
                HistoryView()
                    .tabItem { Label("Verlauf", systemImage: "list.bullet") }
            }
            // Zitat des Tages: beim Öffnen der App, aber nie über einer laufenden Sitzung.
            if showQuote, timer.phase == .idle {
                QuoteView(quote: Quotes.ofDay(quoteDay)) {
                    withAnimation(.easeInOut(duration: 0.5)) { showQuote = false }
                }
                .transition(.opacity)
                .zIndex(1)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            // Beim Verlassen der App (Home-Bildschirm, andere App, Sperren) wird das Zitat schon
            // vorbereitet, damit es bei der Rückkehr sofort zu sehen ist. `.inactive` (Mitteilungen,
            // Kontrollzentrum) löst es nicht aus, und eine Sitzung wird nie überdeckt.
            if phase == .background {
                showQuote = timer.phase == .idle
            }
            if phase == .active {
                quoteDay = Calendar.current.startOfDay(for: Date())
            }
        }
    }
}

struct QuoteView: View {
    let quote: Quote
    let dismiss: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "quote.opening")
                .font(.title)
                .foregroundStyle(Color.accentColor)
            Text(quote.text)
                .font(.system(.title2, design: .serif))
                .multilineTextAlignment(.center)
                .lineSpacing(6)
            VStack(spacing: 4) {
                Text(quote.author).font(.headline)
                Text(quote.source).font(.footnote).foregroundStyle(.secondary)
            }
            Spacer()
            Text("Tippen zum Fortfahren")
                .font(.footnote)
                .foregroundStyle(.tertiary)
                .padding(.bottom, 24)
        }
        .padding(.horizontal, 36)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color("Background").ignoresSafeArea())
        .contentShape(Rectangle())
        .onTapGesture(perform: dismiss)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Schließt das Zitat des Tages")
    }
}

#if DEBUG
enum DemoData {
    /// Vergibt Beispiel-Bewertungen an unbewertete Sitzungen (nur für Tests im Simulator).
    static func fillRatings(_ context: ModelContext) {
        let sessions = (try? context.fetch(FetchDescriptor<MeditationSession>(sortBy: [SortDescriptor(\.startDate)]))) ?? []
        for (index, session) in sessions.enumerated() where !session.hasRating && index % 4 != 3 {
            let trend = index * 3 / max(sessions.count, 1)
            session.calm = min(10, 4 + trend + (index * 7) % 3)
            session.joy = min(10, 3 + trend + (index * 5) % 4)
            session.focus = min(10, 5 + trend + (index * 3) % 3)
        }
        try? context.save()
    }

    /// Füllt eine leere Datenbank mit Beispielsitzungen (nur für Tests im Simulator).
    static func seedIfEmpty(_ context: ModelContext) {
        let count = (try? context.fetchCount(FetchDescriptor<MeditationSession>())) ?? 0
        guard count == 0 else { return }
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        for back in 0..<75 {
            let seed = (back * 37 + 11) % 10
            if seed < 3 && back > 4 { continue }
            let day = cal.date(byAdding: .day, value: -back, to: today)!
            let sessions = seed > 7 ? 2 : 1
            for i in 0..<sessions {
                let start = cal.date(byAdding: .minute, value: 7 * 60 + i * 12 * 60 + seed * 3, to: day)!
                guard start < Date() else { continue }
                let minutes = [10, 15, 20, 30, 45][(back + i + seed) % 5]
                context.insert(MeditationSession(startDate: start, duration: TimeInterval(minutes * 60)))
            }
        }
        try? context.save()
    }
}
#endif
