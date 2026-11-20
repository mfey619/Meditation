import SwiftData
import SwiftUI

struct TimerView: View {
    @Environment(TimerModel.self) private var timer
    @Environment(\.scenePhase) private var scenePhase
    @Query private var sessions: [MeditationSession]

    @AppStorage("minutes") private var minutes = 20
    @AppStorage("prepSeconds") private var prepSeconds = 10
    @AppStorage("intervalMinutes") private var intervalMinutes = 0
    @AppStorage(GongPlayer.defaultsKey) private var gongSound = GongPlayer.sounds[0].id
    @State private var confirmStop = false

    private let presets = [5, 10, 15, 20, 30, 45, 60]

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color.accentColor.opacity(0.07), Color("Background")],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            switch timer.phase {
            case .idle: setup
            case .finished: finished
            default: active
            }
        }
        .toolbar(timer.phase == .idle ? .visible : .hidden, for: .tabBar)
        .animation(.easeInOut(duration: 0.3), value: timer.phase)
        .onAppear { GongNotifications.requestPermission() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { timer.tick() }
        }
    }

    // MARK: - Einstellen

    private var setup: some View {
        VStack(spacing: 28) {
            Spacer()
            HStack(spacing: 28) {
                stepButton("minus") { minutes = max(1, minutes - 1) }
                VStack(spacing: 0) {
                    Text("\(minutes)")
                        .font(.system(size: 88, weight: .thin, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    Text("Minuten").foregroundStyle(.secondary)
                }
                .frame(minWidth: 150)
                stepButton("plus") { minutes = min(180, minutes + 1) }
            }
            HStack(spacing: 6) {
                ForEach(presets, id: \.self) { preset in
                    Button("\(preset)") { withAnimation { minutes = preset } }
                        .font(.headline)
                        .frame(maxWidth: 48)
                        .frame(height: 44)
                        .background(minutes == preset ? Color.accentColor : Color("Card"),
                                    in: Capsule())
                        .foregroundStyle(minutes == preset ? .white : .primary)
                }
            }
            .padding(.horizontal)
            VStack(spacing: 0) {
                optionRow("Vorbereitung", systemImage: "hourglass", selection: $prepSeconds,
                          options: [(0, "Aus"), (5, "5 Sek."), (10, "10 Sek."), (30, "30 Sek."), (60, "1 Min.")])
                Divider().padding(.leading, 48)
                optionRow("Gong-Ton", systemImage: "speaker.wave.2", selection: $gongSound,
                          options: GongPlayer.sounds.map { ($0.id, $0.name) })
                    .onChange(of: gongSound) { timer.previewGong() }
                Divider().padding(.leading, 48)
                optionRow("Intervall-Gong", systemImage: "bell", selection: $intervalMinutes,
                          options: [(0, "Aus"), (1, "jede Min."), (2, "alle 2 Min."), (5, "alle 5 Min."),
                                    (10, "alle 10 Min."), (15, "alle 15 Min.")])
            }
            .background(Color("Card"), in: RoundedRectangle(cornerRadius: 14))
            .padding(.horizontal)
            Spacer()
            Button {
                timer.start(minutes: minutes, prepSeconds: prepSeconds, intervalMinutes: intervalMinutes)
            } label: {
                Text("Beginnen")
                    .font(.title3.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .padding(.horizontal, 32)
            Text(todaySummary)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.bottom, 12)
        }
    }

    private var todaySummary: String {
        let today = sessions.filter { Calendar.current.isDateInToday($0.startDate) }
        guard !today.isEmpty else { return "Heute noch nicht meditiert" }
        return "Heute: \(formatDuration(today.reduce(0) { $0 + $1.duration })) · \(sessionCountText(today.count))"
    }

    private func stepButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.title2)
                .frame(width: 52, height: 52)
                .background(Color("Card"), in: Circle())
        }
        .buttonRepeatBehavior(.enabled)
        .accessibilityLabel(symbol == "plus" ? "Eine Minute mehr" : "Eine Minute weniger")
    }

    private func optionRow<Value: Hashable>(_ title: String, systemImage: String, selection: Binding<Value>,
                                            options: [(Value, String)]) -> some View {
        HStack {
            Label(title, systemImage: systemImage)
            Spacer()
            Picker(title, selection: selection) {
                ForEach(options, id: \.0) { Text($0.1).tag($0.0) }
            }
            .labelsHidden()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
    }

    // MARK: - Laufende Sitzung

    private var active: some View {
        VStack(spacing: 48) {
            Spacer()
            ZStack {
                Circle().stroke(Color.accentColor.opacity(0.15), lineWidth: 10)
                Circle()
                    .trim(from: 0, to: timer.progress)
                    .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 0.25), value: timer.progress)
                VStack(spacing: 6) {
                    Text(statusText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(clock(timer.remaining))
                        .font(.system(size: 68, weight: .thin, design: .rounded))
                        .monospacedDigit()
                }
            }
            .frame(width: 280, height: 280)
            Spacer()
            HStack(spacing: 40) {
                roundButton("stop.fill", label: "Beenden", tint: .secondary) {
                    if timer.phase == .preparing {
                        timer.endEarly(save: false)
                    } else {
                        confirmStop = true
                    }
                }
                if timer.phase != .preparing {
                    roundButton(timer.phase == .paused ? "play.fill" : "pause.fill",
                                label: timer.phase == .paused ? "Fortsetzen" : "Pause", tint: .accentColor) {
                        timer.phase == .paused ? timer.resume() : timer.pause()
                    }
                }
            }
            .padding(.bottom, 40)
        }
        .confirmationDialog("Sitzung beenden?", isPresented: $confirmStop, titleVisibility: .visible) {
            Button("Beenden und speichern") { timer.endEarly(save: true) }
            Button("Verwerfen", role: .destructive) { timer.endEarly(save: false) }
            Button("Weiter meditieren", role: .cancel) {}
        }
    }

    private var statusText: String {
        switch timer.phase {
        case .preparing: return "Vorbereitung"
        case .paused: return "Pausiert"
        default: return "Meditation"
        }
    }

    private func roundButton(_ symbol: String, label: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.title2)
                    .frame(width: 68, height: 68)
                    .background(tint.opacity(0.18), in: Circle())
                Text(label).font(.footnote)
            }
            .foregroundStyle(tint)
        }
    }

    private func clock(_ seconds: TimeInterval) -> String {
        let total = Int(seconds.rounded(.up))
        return total >= 3600
            ? String(format: "%d:%02d:%02d", total / 3600, total / 60 % 60, total % 60)
            : String(format: "%02d:%02d", total / 60, total % 60)
    }

    // MARK: - Abschluss

    private var finished: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(Color.accentColor)
            Text("Sitzung abgeschlossen").font(.title2.weight(.semibold))
            Text("\(formatDuration(timer.lastDuration)) meditiert")
                .foregroundStyle(.secondary)
            Text(todaySummary)
                .font(.footnote)
                .foregroundStyle(.secondary)
            if let session = timer.lastSession {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Wie war es? (freiwillig)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    RatingEditor(session: session)
                }
                .padding(14)
                .background(Color("Card"), in: RoundedRectangle(cornerRadius: 14))
                .padding(.horizontal)
                .padding(.top, 8)
            }
            Spacer()
            Button {
                timer.dismissFinished()
            } label: {
                Text("Fertig")
                    .font(.title3.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .padding(.horizontal, 32)
            .padding(.bottom, 40)
        }
    }
}
