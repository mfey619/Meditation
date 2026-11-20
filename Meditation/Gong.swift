import AVFoundation
import UserNotifications

/// Spielt den Gong – auch im Hintergrund und bei gesperrtem iPhone.
final class GongPlayer {
    /// Wählbare Gong-Töne; `id` entspricht der Datei `gong_<id>.wav`.
    static let sounds: [(id: String, name: String)] = [
        ("schale", "Klangschale"),
        ("schale_hoch", "Helle Klangschale"),
        ("gong_tief", "Tiefer Gong"),
        ("glocke", "Tempelglocke"),
        ("zimbel", "Zimbeln"),
    ]
    static let defaultsKey = "gongSound"

    private var players: [String: AVAudioPlayer] = [:]
    private var current: AVAudioPlayer?
    /// Unhörbare Endlosschleife: hält die App während einer Sitzung im Hintergrund wach,
    /// damit der Timer weiterläuft und der Gong pünktlich ertönt.
    private var keepAlive: AVAudioPlayer?

    init() {
        // .playback: Ton auch bei stummgeschaltetem iPhone; andere Audio-Apps laufen weiter.
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
        for sound in Self.sounds {
            if let url = Bundle.main.url(forResource: "gong_\(sound.id)", withExtension: "wav") {
                players[sound.id] = try? AVAudioPlayer(contentsOf: url)
            }
        }
        if let url = Bundle.main.url(forResource: "silence", withExtension: "wav") {
            keepAlive = try? AVAudioPlayer(contentsOf: url)
            keepAlive?.numberOfLoops = -1
            keepAlive?.volume = 0
        }
    }

    func play() {
        try? AVAudioSession.sharedInstance().setActive(true)
        let id = UserDefaults.standard.string(forKey: Self.defaultsKey) ?? Self.sounds[0].id
        current?.stop()
        current = players[id] ?? players[Self.sounds[0].id]
        current?.currentTime = 0
        current?.play()
    }

    func startKeepAlive() {
        try? AVAudioSession.sharedInstance().setActive(true)
        keepAlive?.play()
    }

    func stopKeepAlive() {
        keepAlive?.pause()
    }
}

/// Stille Mitteilung zum Sitzungsende (Hinweis auf dem Sperrbildschirm; den Ton spielt die App selbst).
enum GongNotifications {
    private static let delegate = ForegroundSilencer()

    static func install() {
        UNUserNotificationCenter.current().delegate = delegate
    }

    /// Fragt die Erlaubnis schon beim ersten Öffnen ab, damit der Dialog keine Sitzung stört.
    static func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) { _, _ in }
    }

    static func scheduleEnd(after offset: TimeInterval, title: String, body: String) {
        guard offset > 0.5 else { return }
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            guard settings.authorizationStatus == .authorized else { return }
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: offset, repeats: false)
            center.add(UNNotificationRequest(identifier: "sessionEnd", content: content, trigger: trigger))
        }
    }

    static func cancel() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    /// Im Vordergrund ist der Abschluss-Bildschirm zu sehen – dann keine Mitteilung zeigen.
    private final class ForegroundSilencer: NSObject, UNUserNotificationCenterDelegate {
        func userNotificationCenter(_ center: UNUserNotificationCenter,
                                    willPresent notification: UNNotification,
                                    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
            completionHandler([])
        }
    }
}
