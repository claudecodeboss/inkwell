import Foundation

/// Общие настройки приложения и виджета. Хранятся в App Group, чтобы виджет видел изменения.
struct StudySettings: Equatable {
    static let appGroup = "group.com.inkwell.shared"

    var level: Level = .b1
    var difficulty: Difficulty = .review
    var track: Track = .mix
    var wordFormat: WordFormat = .both
    /// Как часто меняется карточка на экране блокировки, в минутах.
    var intervalMinutes: Int = 30
    /// Показывать перевод на экране блокировки (выключить — режим самопроверки).
    var showTranslation: Bool = true
    var hideLearned: Bool = true
    var learned: Set<String> = []
    /// Сдвиг, который увеличивает кнопка «Дальше» в приложении.
    var offset: Int = 0

    static let intervalOptions = [15, 30, 60, 120, 240]

    // MARK: Storage

    static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroup) ?? .standard
    }

    /// true, если App Group реально подключена (при некоторых способах установки её нет).
    static var isSharedWithWidget: Bool {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup) != nil
    }

    private enum Key {
        static let level = "level"
        static let difficulty = "difficulty"
        static let track = "track"
        static let wordFormat = "wordFormat"
        static let interval = "intervalMinutes"
        static let showTranslation = "showTranslation"
        static let hideLearned = "hideLearned"
        static let learned = "learned"
        static let offset = "offset"
        static let saved = "hasSaved"
    }

    static func load() -> StudySettings {
        let d = defaults
        var s = StudySettings()
        guard d.bool(forKey: Key.saved) else { return s }
        if let raw = d.string(forKey: Key.level), let v = Level(rawValue: raw) { s.level = v }
        if let raw = d.string(forKey: Key.difficulty), let v = Difficulty(rawValue: raw) { s.difficulty = v }
        if let raw = d.string(forKey: Key.track), let v = Track(rawValue: raw) { s.track = v }
        if let raw = d.string(forKey: Key.wordFormat), let v = WordFormat(rawValue: raw) { s.wordFormat = v }
        let interval = d.integer(forKey: Key.interval)
        if interval > 0 { s.intervalMinutes = interval }
        s.showTranslation = d.bool(forKey: Key.showTranslation)
        s.hideLearned = d.bool(forKey: Key.hideLearned)
        s.learned = Set(d.stringArray(forKey: Key.learned) ?? [])
        s.offset = d.integer(forKey: Key.offset)
        return s
    }

    func save() {
        let d = StudySettings.defaults
        d.set(level.rawValue, forKey: Key.level)
        d.set(difficulty.rawValue, forKey: Key.difficulty)
        d.set(track.rawValue, forKey: Key.track)
        d.set(wordFormat.rawValue, forKey: Key.wordFormat)
        d.set(intervalMinutes, forKey: Key.interval)
        d.set(showTranslation, forKey: Key.showTranslation)
        d.set(hideLearned, forKey: Key.hideLearned)
        d.set(Array(learned).sorted(), forKey: Key.learned)
        d.set(offset, forKey: Key.offset)
        d.set(true, forKey: Key.saved)
    }
}

// MARK: - Rotation

/// Детерминированно выбирает карточку для любого момента времени,
/// поэтому приложение и виджет всегда показывают одно и то же.
enum Rotation {
    static func slot(for date: Date, intervalMinutes: Int) -> Int {
        let seconds = Double(max(intervalMinutes, 1) * 60)
        return Int(floor(date.timeIntervalSince1970 / seconds))
    }

    static func slotStart(_ slot: Int, intervalMinutes: Int) -> Date {
        Date(timeIntervalSince1970: Double(slot * max(intervalMinutes, 1) * 60))
    }

    static func kind(forStep step: Int, track: Track) -> CardKind {
        switch track {
        case .vocabulary: return .vocabulary
        case .grammar: return .grammar
        case .verbs: return .verb
        case .mix:
            // Слова встречаются чаще: слово, правило, слово, глагол…
            let pattern: [CardKind] = [.vocabulary, .grammar, .vocabulary, .verb]
            return pattern[positiveMod(step, pattern.count)]
        }
    }

    static func card(at date: Date, settings: StudySettings, store: ContentStore = .shared) -> Card? {
        let step = slot(for: date, intervalMinutes: settings.intervalMinutes) + settings.offset
        return card(step: step, settings: settings, store: store)
    }

    static func card(step: Int, settings: StudySettings, store: ContentStore = .shared) -> Card? {
        let cardKind = Rotation.kind(forStep: step, track: settings.track)
        var pool = store.pool(kind: cardKind, settings: settings)
        if pool.isEmpty {
            // Запасной вариант: любой непустой раздел.
            for other in CardKind.allCases where other != cardKind {
                pool = store.pool(kind: other, settings: settings)
                if !pool.isEmpty { break }
            }
        }
        guard !pool.isEmpty else { return nil }
        let inner = settings.track == .mix ? step / 4 : step
        let index = positiveMod(inner * stepSize(for: pool.count), pool.count)
        return pool[index]
    }

    /// Шаг, взаимно простой с размером набора: обходит все карточки без повторов.
    private static func stepSize(for count: Int) -> Int {
        for candidate in [7919, 104_729, 15_485_863, 32_452_843] where gcd(candidate, count) == 1 {
            return candidate % max(count, 1) == 0 ? 1 : candidate
        }
        return 1
    }

    private static func gcd(_ a: Int, _ b: Int) -> Int {
        var x = abs(a), y = abs(b)
        while y != 0 { (x, y) = (y, x % y) }
        return x
    }

    static func positiveMod(_ value: Int, _ modulus: Int) -> Int {
        guard modulus > 0 else { return 0 }
        let r = value % modulus
        return r >= 0 ? r : r + modulus
    }
}
