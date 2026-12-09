import SwiftUI

struct LibraryView: View {
    @EnvironmentObject private var model: AppModel
    @State private var kind: CardKind = .vocabulary
    @State private var level: Level? = nil
    @State private var query = ""
    @State private var onlyLearned = false

    private var cards: [Card] {
        model.store.cards(of: kind).filter { card in
            if let level, card.level != level { return false }
            if onlyLearned && !model.isLearned(card) { return false }
            guard !query.isEmpty else { return true }
            let q = query.lowercased()
            return card.headline.lowercased().contains(q)
                || card.gloss.lowercased().contains(q)
                || card.note.lowercased().contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    filters
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 8, trailing: 20))
                }

                Section {
                    ForEach(cards) { card in
                        Button {
                            model.openedCard = card
                        } label: {
                            row(card)
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(Theme.paper)
                        .listRowSeparatorTint(Theme.hairline)
                        .swipeActions(edge: .trailing) {
                            Button(model.isLearned(card) ? "Вернуть" : "Знаю") {
                                model.toggleLearned(card)
                            }
                            .tint(Theme.levelColor(.a2))
                        }
                    }
                } header: {
                    Text("\(cards.count) \(countWord(cards.count))")
                        .font(Theme.label(11))
                        .foregroundStyle(Theme.muted)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Theme.paper.ignoresSafeArea())
            .navigationTitle("Библиотека")
            .searchable(text: $query, prompt: "Поиск по-английски или по-русски")
        }
    }

    // MARK: Filters

    private var filters: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("Раздел", selection: $kind) {
                ForEach(CardKind.allCases) { Text($0.plural).tag($0) }
            }
            .pickerStyle(.segmented)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Chip(title: "Все уровни", selected: level == nil) { level = nil }
                    ForEach(Level.allCases) { l in
                        Chip(title: l.rawValue, selected: level == l, color: Theme.levelColor(l)) { level = l }
                    }
                    Chip(title: "Выученные", selected: onlyLearned) { onlyLearned.toggle() }
                }
            }
        }
    }

    // MARK: Rows

    @ViewBuilder
    private func row(_ card: Card) -> some View {
        switch card.kind {
        case .vocabulary:
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(card.headline)
                        .font(Theme.display(18))
                        .foregroundStyle(Theme.ink)
                    Text(card.gloss)
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.muted)
                }
                Spacer()
                trailing(card)
            }
            .padding(.vertical, 4)
        case .grammar:
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(card.headline)
                        .font(Theme.display(18))
                        .foregroundStyle(Theme.ink)
                    Text(card.gloss)
                        .font(.system(size: 13, weight: .medium, design: .monospaced))
                        .foregroundStyle(Theme.accent)
                }
                Spacer()
                trailing(card)
            }
            .padding(.vertical, 4)
        case .verb:
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(card.headline)
                    .font(Theme.display(17))
                    .foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(card.past)
                    .font(Theme.serif(16))
                    .foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(card.participle)
                    .font(Theme.serif(16))
                    .foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                trailing(card)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.vertical, 6)
        }
    }

    private func trailing(_ card: Card) -> some View {
        HStack(spacing: 6) {
            if model.isLearned(card) {
                Image(systemName: "checkmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Theme.levelColor(.a2))
            }
            LevelBadge(level: card.level)
        }
    }

    private func countWord(_ n: Int) -> String {
        let mod10 = n % 10, mod100 = n % 100
        if mod10 == 1 && mod100 != 11 { return "КАРТОЧКА" }
        if (2...4).contains(mod10) && !(12...14).contains(mod100) { return "КАРТОЧКИ" }
        return "КАРТОЧЕК"
    }
}

struct Chip: View {
    let title: String
    let selected: Bool
    var color: Color = Theme.ink
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(selected ? Theme.card : color)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(Capsule().fill(selected ? color : Color.clear))
                .overlay(Capsule().stroke(selected ? Color.clear : Theme.hairline, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
