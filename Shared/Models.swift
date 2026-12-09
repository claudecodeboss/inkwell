import Foundation

// MARK: - Enums

enum Level: String, Codable, CaseIterable, Identifiable, Comparable {
    case a2 = "A2"
    case b1 = "B1"
    case b2 = "B2"

    var id: String { rawValue }
    var order: Int { Level.allCases.firstIndex(of: self) ?? 0 }

    var blurb: String {
        switch self {
        case .a2: return "Базовый уровень"
        case .b1: return "Средний уровень"
        case .b2: return "Выше среднего"
        }
    }

    static func < (lhs: Level, rhs: Level) -> Bool { lhs.order < rhs.order }
}

/// Что крутится на экране блокировки («русло»).
enum Track: String, Codable, CaseIterable, Identifiable {
    case vocabulary
    case grammar
    case verbs
    case mix

    var id: String { rawValue }

    var title: String {
        switch self {
        case .vocabulary: return "Слова"
        case .grammar: return "Правила"
        case .verbs: return "Глаголы"
        case .mix: return "Микс"
        }
    }

    var subtitle: String {
        switch self {
        case .vocabulary: return "Слова и выражения с переводом"
        case .grammar: return "Времена и правила с примерами"
        case .verbs: return "Три формы неправильных глаголов"
        case .mix: return "Всё по очереди"
        }
    }
}

/// Сложность: насколько широко брать материал вокруг выбранного уровня.
enum Difficulty: String, Codable, CaseIterable, Identifiable {
    case focus
    case review
    case stretch

    var id: String { rawValue }

    var title: String {
        switch self {
        case .focus: return "Ровно мой уровень"
        case .review: return "С повторением"
        case .stretch: return "С вызовом"
        }
    }

    var subtitle: String {
        switch self {
        case .focus: return "Только материал выбранного уровня"
        case .review: return "Добавляет всё, что ниже, — для закрепления"
        case .stretch: return "Добавляет следующий уровень — чтобы расти"
        }
    }

    func levels(around level: Level) -> Set<Level> {
        switch self {
        case .focus:
            return [level]
        case .review:
            return Set(Level.allCases.filter { $0 <= level })
        case .stretch:
            let next = Level.allCases.first { $0.order == level.order + 1 }
            return Set([level] + (next.map { [$0] } ?? []))
        }
    }
}

/// Какие словарные карточки показывать.
enum WordFormat: String, Codable, CaseIterable, Identifiable {
    case both
    case words
    case phrases

    var id: String { rawValue }

    var title: String {
        switch self {
        case .both: return "Всё"
        case .words: return "Слова"
        case .phrases: return "Фразы"
        }
    }
}

enum CardKind: String, Codable, CaseIterable, Identifiable {
    case vocabulary
    case grammar
    case verb

    var id: String { rawValue }

    var label: String {
        switch self {
        case .vocabulary: return "Слово"
        case .grammar: return "Правило"
        case .verb: return "Глагол"
        }
    }

    var plural: String {
        switch self {
        case .vocabulary: return "Слова"
        case .grammar: return "Правила"
        case .verb: return "Глаголы"
        }
    }
}

// MARK: - Raw content (JSON)

struct VocabItem: Codable, Hashable {
    let id: String
    let en: String
    let ru: String
    let pos: String
    let type: String
    let level: Level
    let example: String
    let exampleRu: String

    var isPhrase: Bool { type == "phrase" }
}

struct GrammarRule: Codable, Hashable {
    let id: String
    let level: Level
    let category: String
    let title: String
    let titleRu: String
    let formula: String
    let use: String
    let example: String
    let exampleRu: String
    let tip: String

    var isTense: Bool { category == "tense" }
}

struct IrregularVerb: Codable, Hashable {
    let id: String
    let base: String
    let past: String
    let participle: String
    let ru: String
    let level: Level
    let example: String
    let exampleRu: String
}

// MARK: - Unified card

/// Одна карточка, которую одинаково умеют рисовать и приложение, и виджет.
struct Card: Identifiable, Hashable {
    let id: String
    let kind: CardKind
    let level: Level
    /// Заголовок: слово / название правила / инфинитив.
    let headline: String
    /// Перевод / формула / вторая и третья формы.
    let gloss: String
    /// Короткая метка: часть речи, «время», «irregular».
    let tag: String
    let example: String
    let exampleRu: String
    /// Дополнительно: перевод названия правила, когда использовать, перевод глагола.
    let note: String
    let hint: String

    init(_ v: VocabItem) {
        id = v.id
        kind = .vocabulary
        level = v.level
        headline = v.en
        gloss = v.ru
        tag = v.pos
        example = v.example
        exampleRu = v.exampleRu
        note = ""
        hint = ""
    }

    init(_ g: GrammarRule) {
        id = g.id
        kind = .grammar
        level = g.level
        headline = g.title
        gloss = g.formula
        tag = g.isTense ? "время" : "грамматика"
        example = g.example
        exampleRu = g.exampleRu
        note = g.titleRu + " — " + g.use
        hint = g.tip
    }

    init(_ v: IrregularVerb) {
        id = v.id
        kind = .verb
        level = v.level
        headline = v.base
        gloss = v.past + " · " + v.participle
        tag = v.ru
        example = v.example
        exampleRu = v.exampleRu
        note = v.ru
        hint = ""
        past = v.past
        participle = v.participle
    }

    // Только для глаголов — удобно рисовать три колонки.
    private(set) var past: String = ""
    private(set) var participle: String = ""

    static let sample = Card(
        VocabItem(
            id: "sample",
            en: "make up your mind",
            ru: "принять решение",
            pos: "idiom",
            type: "phrase",
            level: .b1,
            example: "Make up your mind, tea or coffee?",
            exampleRu: "Решай уже: чай или кофе?"
        )
    )
}
