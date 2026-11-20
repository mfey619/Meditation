import Foundation
import Observation
import SwiftData
import UIKit

@Observable
@MainActor
final class TimerModel {
    enum Phase { case idle, preparing, running, paused, finished }

    private(set) var phase: Phase = .idle
    /// Restzeit der aktuellen Phase (Vorbereitung bzw. Meditation) in Sekunden.
    private(set) var remaining: TimeInterval = 0
    private(set) var total: TimeInterval = 0
    /// Dauer der zuletzt abgeschlossenen Sitzung.
    private(set) var lastDuration: TimeInterval = 0
    /// Die zuletzt gespeicherte Sitzung – zum Bewerten auf dem Abschluss-Bildschirm.
    private(set) var lastSession: MeditationSession?

    var progress: Double {
        guard total > 0, phase == .running || phase == .paused else { return 0 }
        return min(1, max(0, 1 - remaining / total))
    }

    var elapsed: TimeInterval {
        switch phase {
        case .running: return max(0, Date().timeIntervalSince(virtualStart ?? Date()))
        case .paused: return pausedElapsed
        default: return 0
        }
    }

    private let context: ModelContext
    private let gong = GongPlayer()
    /// Gedachter Startzeitpunkt: verstrichene Zeit = jetzt − virtualStart (negativ während der Vorbereitung).
    private var virtualStart: Date?
    private var sessionStart = Date()
    private var pausedElapsed: TimeInterval = 0
    private var interval: TimeInterval = 0
    private var intervalsPlayed = 0
    private var ticker: Timer?

    private static let pendingKey = "pendingSession"

    init(context: ModelContext) {
        self.context = context
        restorePending()
    }

    // MARK: - Steuerung

    func start(minutes: Int, prepSeconds: Int, intervalMinutes: Int) {
        guard phase == .idle || phase == .finished else { return }
        total = TimeInterval(minutes * 60)
        interval = TimeInterval(intervalMinutes * 60)
        intervalsPlayed = 0
        let now = Date()
        sessionStart = now.addingTimeInterval(TimeInterval(prepSeconds))
        virtualStart = sessionStart
        if prepSeconds > 0 {
            phase = .preparing
            remaining = TimeInterval(prepSeconds)
        } else {
            phase = .running
            remaining = total
            gong.play()
        }
        activate()
    }

    func pause() {
        guard phase == .running, let virtualStart else { return }
        pausedElapsed = Date().timeIntervalSince(virtualStart)
        phase = .paused
        deactivate()
    }

    func resume() {
        guard phase == .paused else { return }
        virtualStart = Date().addingTimeInterval(-pausedElapsed)
        phase = .running
        activate()
    }

    /// Bricht die laufende Sitzung ab; auf Wunsch wird die bisher meditierte Zeit gespeichert.
    func endEarly(save: Bool) {
        guard phase == .preparing || phase == .running || phase == .paused else { return }
        let meditated = elapsed
        deactivate()
        if save, meditated >= 1 {
            store(duration: meditated)
            lastDuration = meditated
            phase = .finished
        } else {
            phase = .idle
        }
    }

    /// Probeton für den gerade gewählten Gong.
    func previewGong() {
        gong.play()
    }

    func dismissFinished() {
        try? context.save()   // sichert die eben vergebene Bewertung
        if phase == .finished { phase = .idle }
    }

    /// Gleicht den Zustand mit der Uhr ab – wird vom Ticker und beim Zurückkehren in die App aufgerufen.
    func tick() {
        guard phase == .preparing || phase == .running, let virtualStart else { return }
        let elapsed = Date().timeIntervalSince(virtualStart)
        if elapsed < 0 {
            phase = .preparing
            remaining = -elapsed
            return
        }
        if phase == .preparing {
            phase = .running
            if elapsed < 2 { gong.play() }
        }
        if elapsed >= total {
            deactivate()
            store(duration: total)
            lastDuration = total
            remaining = 0
            phase = .finished
            // Nur pünktlich gongen – nicht nachträglich, falls die App zwischendurch angehalten war.
            if elapsed - total < 2 { gong.play() }
            return
        }
        remaining = total - elapsed
        if interval > 0 {
            let passed = Int(elapsed / interval)
            if passed > intervalsPlayed {
                intervalsPlayed = passed
                if elapsed - Double(passed) * interval < 2 { gong.play() }
            }
        }
    }

    // MARK: - Intern

    private func activate() {
        UIApplication.shared.isIdleTimerDisabled = true
        gong.startKeepAlive()
        ticker?.invalidate()
        let timer = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        ticker = timer
        scheduleNotifications()
        savePending()
    }

    private func deactivate() {
        UIApplication.shared.isIdleTimerDisabled = false
        gong.stopKeepAlive()
        ticker?.invalidate()
        ticker = nil
        GongNotifications.cancel()
        UserDefaults.standard.removeObject(forKey: Self.pendingKey)
    }

    private func store(duration: TimeInterval) {
        let session = MeditationSession(startDate: sessionStart, duration: duration)
        context.insert(session)
        lastSession = session
        try? context.save()
    }

    private func scheduleNotifications() {
        guard let virtualStart else { return }
        GongNotifications.cancel()
        let elapsed = Date().timeIntervalSince(virtualStart)
        GongNotifications.scheduleEnd(after: total - elapsed, title: "Meditation beendet",
                                      body: "Deine Sitzung über \(formatDuration(total)) ist abgeschlossen.")
    }

    // MARK: - Überleben, falls iOS die App im Hintergrund beendet

    private func savePending() {
        guard let virtualStart else { return }
        UserDefaults.standard.set([
            "virtualStart": virtualStart.timeIntervalSince1970,
            "sessionStart": sessionStart.timeIntervalSince1970,
            "total": total,
            "interval": interval,
        ], forKey: Self.pendingKey)
    }

    private func restorePending() {
        guard let saved = UserDefaults.standard.dictionary(forKey: Self.pendingKey) as? [String: Double],
              let start = saved["virtualStart"], let session = saved["sessionStart"],
              let total = saved["total"], total > 0 else { return }
        virtualStart = Date(timeIntervalSince1970: start)
        sessionStart = Date(timeIntervalSince1970: session)
        self.total = total
        interval = saved["interval"] ?? 0
        let elapsed = Date().timeIntervalSince(virtualStart!)
        intervalsPlayed = interval > 0 ? max(0, Int(elapsed / interval)) : 0
        phase = elapsed < 0 ? .preparing : .running
        activate()
        tick()
    }
}
