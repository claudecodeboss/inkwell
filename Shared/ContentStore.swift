import Foundation

/// Загружает весь учебный материал из JSON-файлов, встроенных в приложение и виджет.
final class ContentStore {
    static let shared = ContentStore()

    let vocabulary: [Card]
    let grammar: [Card]
    let verbs: [Card]
    private let byID: [String: Card]

    private init() {
        let v: [VocabItem] = ContentStore.load("vocabulary")
        let g: [GrammarRule] = ContentStore.load("grammar")
        let i: [IrregularVerb] = ContentStore.load("irregular_verbs")
        vocabulary = v.map(Card.init)
        grammar = g.map(Card.init)
        verbs = i.map(Card.init)

        var map: [String: Card] = [:]
        for card in vocabulary + grammar + verbs { map[card.id] = card }
        byID = map
    }

    func card(id: String) -> Card? { byID[id] }

    func cards(of kind: CardKind) -> [Card] {
        switch kind {
        case .vocabulary: return vocabulary
        case .grammar: return grammar
        case .verb: return verbs
        }
    }

    /// Карточки, которые подходят под настройки (уровень, сложность, формат, «выучено»).
    func pool(kind: CardKind, settings: StudySettings) -> [Card] {
        let levels = settings.difficulty.levels(around: settings.level)
        var result = cards(of: kind).filter { levels.contains($0.level) }

        if kind == .vocabulary {
            switch settings.wordFormat {
            case .both: break
            case .words: result = result.filter { !ContentStore.isPhrase($0) }
            case .phrases: result = result.filter { ContentStore.isPhrase($0) }
            }
        }

        if settings.hideLearned {
            let learned = settings.learned
            let fresh = result.filter { !learned.contains($0.id) }
            // Если выучено всё — не оставляем виджет пустым.
            if !fresh.isEmpty { result = fresh }
        }
        return result
    }

    private static func isPhrase(_ card: Card) -> Bool {
        let phraseTags: Set<String> = ["phrase", "phrasal verb", "idiom"]
        return phraseTags.contains(card.tag) || card.headline.contains(" ")
    }

    private static func load<T: Decodable>(_ name: String) -> [T] {
        let bundles = [Bundle.main, Bundle(for: ContentStore.self)]
        for bundle in bundles {
            guard let url = bundle.url(forResource: name, withExtension: "json"),
                  let data = try? Data(contentsOf: url) else { continue }
            do {
                return try JSONDecoder().decode([T].self, from: data)
            } catch {
                print("Inkwell: не удалось прочитать \(name).json — \(error)")
            }
        }
        return []
    }
}
