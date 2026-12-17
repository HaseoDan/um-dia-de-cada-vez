import Foundation

enum PhraseService {
    private static let headerPhrases = [
        "Cuide de você com carinho. Cada pequeno passo importa. ❤️",
        "Você também merece todo o cuidado e carinho do mundo. 🌷",
        "Seu bem-estar importa. Vá no seu tempo, um dia de cada vez. 💗"
    ]

    private static let footerPhrases = [
        "Você não precisa resolver tudo hoje. Um passo de cada vez, com carinho e paciência.",
        "Não se cobre tanto. Você está fazendo o seu melhor, e isso importa. ❤️",
        "Mesmo os pequenos passos levam você a grandes conquistas. Continue com carinho. 🌸"
    ]
    private static let reminderPhrases = [
        "Está na hora de cuidar de você",
        "Seu cuidado também merece espaço",
        "Um pequeno gesto de carinho por você"
    ]

    static func header(for date: Date = .now, calendar: Calendar = .current) -> String {
        phrase(from: headerPhrases, for: date, calendar: calendar, offset: 0)
    }

    static func footer(for date: Date = .now, calendar: Calendar = .current) -> String {
        phrase(from: footerPhrases, for: date, calendar: calendar, offset: 1)
    }

    static func reminder(for date: Date = .now, calendar: Calendar = .current) -> String {
        phrase(from: reminderPhrases, for: date, calendar: calendar, offset: 2)
    }

    private static func phrase(from phrases: [String], for date: Date, calendar: Calendar, offset: Int) -> String {
        let anchor = calendar.date(from: DateComponents(year: 2001, month: 1, day: 1))
            ?? calendar.startOfDay(for: date)
        let day = calendar.dateComponents([.day], from: anchor, to: calendar.startOfDay(for: date)).day ?? 0
        let remainder = (day + offset) % phrases.count
        return phrases[remainder >= 0 ? remainder : remainder + phrases.count]
    }
}
