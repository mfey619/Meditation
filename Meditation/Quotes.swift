import Foundation

struct Quote {
    let text: String
    let author: String
    let source: String
}

/// Zitate mit belegbarer Quelle. Die deutschen Fassungen sind eigene, sinngetreue Übertragungen;
/// die Stellen aus dem Tao Te King folgen der Übersetzung von Richard Wilhelm (1911),
/// Angelus Silesius und Meister Eckhart sind behutsam ins heutige Deutsch gebracht.
enum Quotes {
    /// Das Zitat des Tages: bleibt den ganzen Tag gleich und wechselt um Mitternacht.
    static func ofDay(_ date: Date = Date(), calendar: Calendar = .current) -> Quote {
        let day = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        return all[day % all.count]
    }

    static let all: [Quote] = [
        Quote(text: "Vom Geist geführt sind die Dinge, vom Geist beherrscht, vom Geist gemacht.",
              author: "Buddha", source: "Dhammapada, Vers 1"),
        Quote(text: "Wer andere kennt, ist klug. Wer sich selber kennt, ist weise.",
              author: "Laotse", source: "Tao Te King, Kapitel 33"),
        Quote(text: "Den Buddha-Weg studieren heißt, sich selbst studieren. Sich selbst studieren heißt, sich selbst vergessen.",
              author: "Dōgen", source: "Genjōkōan"),
        Quote(text: "Das Auge, in dem ich Gott sehe, ist dasselbe Auge, darin Gott mich sieht.",
              author: "Meister Eckhart", source: "Predigt 12 „Qui audit me“"),
        Quote(text: "Wie eine Lampe an windstillem Ort nicht flackert – so ist der Yogi, dessen Geist gesammelt ist.",
              author: "Bhagavad Gita", source: "Kapitel 6, Vers 19"),
        Quote(text: "Niemals hört Hass durch Hass auf in dieser Welt; durch Nicht-Hass allein hört er auf. Das ist ein ewiges Gesetz.",
              author: "Buddha", source: "Dhammapada, Vers 5"),
        Quote(text: "Die Rose ist ohne Warum; sie blühet, weil sie blühet. Sie achtet nicht ihrer selbst, fragt nicht, ob man sie siehet.",
              author: "Angelus Silesius", source: "Cherubinischer Wandersmann I, 289"),
        Quote(text: "Im Anfänger-Geist gibt es viele Möglichkeiten, im Geist des Experten nur wenige.",
              author: "Shunryu Suzuki", source: "Zen-Geist, Anfänger-Geist"),
        Quote(text: "Wenn es eine Abhilfe gibt, wozu dann verdrossen sein? Und wenn es keine Abhilfe gibt, was nützt es, verdrossen zu sein?",
              author: "Shantideva", source: "Bodhicaryāvatāra, Kapitel 6, Vers 10"),
        Quote(text: "Unruhig ist unser Herz, bis es ruht in dir.",
              author: "Augustinus", source: "Bekenntnisse I, 1"),
        Quote(text: "Eine Reise von tausend Meilen beginnt vor deinen Füßen.",
              author: "Laotse", source: "Tao Te King, Kapitel 64"),
        Quote(text: "Schwer zu zügeln ist der Geist, flüchtig, er lässt sich nieder, wo er will. Ihn zu zähmen ist gut; ein gezähmter Geist bringt Glück.",
              author: "Buddha", source: "Dhammapada, Vers 35"),
        Quote(text: "Yoga ist das Zur-Ruhe-Kommen der Bewegungen des Geistes.",
              author: "Patanjali", source: "Yoga-Sutra 1.2"),
        Quote(text: "Nichts soll dich verwirren, nichts dich erschrecken. Alles vergeht, Gott ändert sich nicht. Wer Gott hat, dem fehlt nichts. Gott allein genügt.",
              author: "Teresa von Ávila", source: "„Nada te turbe“"),
        Quote(text: "Einatmend beruhige ich meinen Körper. Ausatmend lächle ich.",
              author: "Thich Nhat Hanh", source: "Being Peace"),
        Quote(text: "Der höchste Weg ist nicht schwer, wenn man nur aufhört zu wählen.",
              author: "Sengcan", source: "Xinxinming"),
        Quote(text: "Halt an, wo läufst du hin? Der Himmel ist in dir. Suchst du Gott anderswo, du verfehlst ihn für und für.",
              author: "Angelus Silesius", source: "Cherubinischer Wandersmann I, 82"),
        Quote(text: "Schaffe Leere bis zum Höchsten! Wahre die Stille bis zum Völligsten!",
              author: "Laotse", source: "Tao Te King, Kapitel 16"),
        Quote(text: "Wie ein fester Fels vom Wind nicht bewegt wird, so wanken die Weisen nicht bei Lob und Tadel.",
              author: "Buddha", source: "Dhammapada, Vers 81"),
        Quote(text: "Alles wird gut sein, und alles wird gut sein, und alle Dinge werden gut sein.",
              author: "Juliana von Norwich", source: "Offenbarungen der göttlichen Liebe, Kapitel 27"),
        Quote(text: "Lerne den Schritt zurück, der das Licht nach innen wendet und das Selbst erhellt.",
              author: "Dōgen", source: "Fukanzazengi"),
        Quote(text: "Dein Anrecht gilt allein dem Handeln, niemals seinen Früchten.",
              author: "Bhagavad Gita", source: "Kapitel 2, Vers 47"),
        Quote(text: "Verfolge nicht das Vergangene, verliere dich nicht im Zukünftigen. Das Vergangene ist vorbei, das Zukünftige noch nicht gekommen.",
              author: "Buddha", source: "Bhaddekaratta-Sutta (Majjhima-Nikāya 131)"),
        Quote(text: "Die Leute sollten nicht so viel nachdenken, was sie tun sollten; sie sollten vielmehr bedenken, was sie wären.",
              author: "Meister Eckhart", source: "Reden der Unterweisung, Kapitel 4"),
        Quote(text: "Die Menschen spiegeln sich nicht im fließenden Wasser, sondern im stillen Wasser.",
              author: "Zhuangzi", source: "Zhuangzi, Kapitel 5"),
        Quote(text: "Wo fände ich genug Leder, um die ganze Erde zu bedecken? Mit dem Leder meiner Schuhsohlen allein ist die ganze Erde bedeckt.",
              author: "Shantideva", source: "Bodhicaryāvatāra, Kapitel 5, Vers 13"),
        Quote(text: "Mag einer in der Schlacht tausendmal tausend Männer besiegen – der größte Sieger ist, wer sich selbst besiegt.",
              author: "Buddha", source: "Dhammapada, Vers 103"),
        Quote(text: "Am Abend des Lebens wird man uns nach der Liebe richten.",
              author: "Johannes vom Kreuz", source: "Worte von Licht und Liebe, 59"),
        Quote(text: "Höchste Güte ist wie das Wasser. Des Wassers Güte ist es, allen Wesen zu nützen ohne Streit.",
              author: "Laotse", source: "Tao Te King, Kapitel 8"),
        Quote(text: "Einatmend weiß er: Ich atme ein. Ausatmend weiß er: Ich atme aus.",
              author: "Buddha", source: "Satipaṭṭhāna-Sutta (Majjhima-Nikāya 10)"),
        Quote(text: "Der Mensch erhebe sich selbst durch das Selbst und erniedrige sich nicht; denn das Selbst allein ist des Selbstes Freund und des Selbstes Feind.",
              author: "Bhagavad Gita", source: "Kapitel 6, Vers 5"),
        Quote(text: "Reinheit und Stille sind der Welt Richtmaß.",
              author: "Laotse", source: "Tao Te King, Kapitel 45"),
        Quote(text: "Aus Meditation entsteht Weisheit; ohne Meditation schwindet Weisheit.",
              author: "Buddha", source: "Dhammapada, Vers 282"),
        Quote(text: "Vergänglich sind alle Gestaltungen. Strebt unermüdlich weiter.",
              author: "Buddha", source: "Mahāparinibbāna-Sutta (Dīgha-Nikāya 16)"),
    ]
}
