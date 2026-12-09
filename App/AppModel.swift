import SwiftUI
import WidgetKit
import Combine

@MainActor
final class AppModel: ObservableObject {
    @Published var settings: StudySettings {
        didSet {
            guard settings != oldValue else { return }
            settings.save()
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
    @Published var now = Date()
    @Published var openedCard: Card?
    @Published var selectedTab: Tab = .today

    enum Tab: Hashable { case today, library, settings }

    let store = ContentStore.shared

    init() {
        settings = StudySettings.load()
    }

    var currentCard: Card? {
        Rotation.card(at: now, settings: settings, store: store)
    }

    /// Следующие карточки, которые появятся на экране блокировки.
    func upcoming(_ count: Int) -> [(date: Date, card: Card)] {
        let interval = settings.intervalMinutes
        let slot = Rotation.slot(for: now, intervalMinutes: interval)
        return (1...max(count, 1)).compactMap { i -> (date: Date, card: Card)? in
            guard let card = Rotation.card(step: slot + i + settings.offset, settings: settings, store: store) else {
                return nil
            }
            return (Rotation.slotStart(slot + i, intervalMinutes: interval), card)
        }
    }

    func nextCard() { settings.offset += 1 }
    func previousCard() { settings.offset -= 1 }

    func isLearned(_ card: Card) -> Bool { settings.learned.contains(card.id) }

    func toggleLearned(_ card: Card) {
        if settings.learned.contains(card.id) {
            settings.learned.remove(card.id)
        } else {
            settings.learned.insert(card.id)
        }
    }

    func resetLearned() { settings.learned.removeAll() }

    /// Сколько карточек в текущем наборе и сколько из них выучено.
    var progress: (learned: Int, total: Int) {
        var all = settings
        all.hideLearned = false
        let kinds: [CardKind]
        switch settings.track {
        case .vocabulary: kinds = [.vocabulary]
        case .grammar: kinds = [.grammar]
        case .verbs: kinds = [.verb]
        case .mix: kinds = CardKind.allCases
        }
        let ids = kinds.flatMap { store.pool(kind: $0, settings: all) }.map(\.id)
        return (ids.filter { settings.learned.contains($0) }.count, ids.count)
    }

    func handle(url: URL) {
        guard url.scheme == "inkwell", url.host == "card" else { return }
        let id = url.lastPathComponent
        if let card = store.card(id: id) {
            selectedTab = .today
            openedCard = card
        }
    }
}
