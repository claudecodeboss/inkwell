import SwiftUI

struct TodayView: View {
    @EnvironmentObject private var model: AppModel
    @State private var reveal = false
    @AppStorage("tipDismissed") private var tipDismissed = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    header

                    if let card = model.currentCard {
                        VStack(alignment: .leading, spacing: 12) {
                            SmallCaps(text: "Сейчас на экране блокировки")
                            CardView(
                                card: card,
                                revealTranslation: model.settings.showTranslation || reveal,
                                learned: model.isLearned(card)
                            )
                            .id(card.id)
                            .transition(.asymmetric(
                                insertion: .move(edge: .trailing).combined(with: .opacity),
                                removal: .opacity
                            ))
                            .onTapGesture { model.openedCard = card }

                            actions(for: card)
                        }
                    } else {
                        Text("Нет карточек под эти настройки. Попробуйте другой уровень или сложность.")
                            .foregroundStyle(Theme.muted)
                    }

                    if !tipDismissed { widgetTip }

                    upcomingList

                    if let card = model.currentCard {
                        VStack(alignment: .leading, spacing: 12) {
                            SmallCaps(text: "Так это выглядит")
                            LockScreenPreview(
                                card: card,
                                showTranslation: model.settings.showTranslation,
                                now: model.now
                            )
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
            .background(Theme.paper.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    // MARK: Header

    private var header: some View {
        let progress = model.progress
        return VStack(alignment: .leading, spacing: 6) {
            Text(model.now, format: .dateTime.weekday(.wide).day().month(.wide))
                .font(Theme.label(12))
                .tracking(1.2)
                .textCase(.uppercase)
                .foregroundStyle(Theme.muted)
            HStack(alignment: .lastTextBaseline) {
                Text("Inkwell")
                    .font(Theme.display(40))
                    .foregroundStyle(Theme.ink)
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(progress.learned) / \(progress.total)")
                        .font(.system(size: 15, weight: .semibold, design: .monospaced))
                        .foregroundStyle(Theme.ink)
                    SmallCaps(text: "выучено", size: 9)
                }
            }
            ProgressLine(value: progress.total == 0 ? 0 : Double(progress.learned) / Double(progress.total))
            Text("\(model.settings.track.title) · \(model.settings.level.rawValue) · \(model.settings.difficulty.title.lowercased())")
                .font(.system(size: 14))
                .foregroundStyle(Theme.muted)
        }
        .padding(.top, 12)
    }

    // MARK: Actions

    private func actions(for card: Card) -> some View {
        HStack(spacing: 10) {
            Button {
                withAnimation(.easeOut(duration: 0.25)) {
                    reveal = false
                    model.previousCard()
                }
            } label: {
                Image(systemName: "arrow.uturn.backward")
                    .frame(width: 22)
            }
            .buttonStyle(InkButtonStyle())
            .frame(width: 58)
            .accessibilityLabel("Предыдущая")

            if !model.settings.showTranslation && card.kind == .vocabulary && !reveal {
                Button("Перевод") { withAnimation { reveal = true } }
                    .buttonStyle(InkButtonStyle())
            } else {
                Button(model.isLearned(card) ? "Вернуть" : "Знаю") {
                    withAnimation(.easeOut(duration: 0.25)) {
                        reveal = false
                        model.toggleLearned(card)
                    }
                }
                .buttonStyle(InkButtonStyle())
            }

            Button {
                withAnimation(.easeOut(duration: 0.25)) {
                    reveal = false
                    model.nextCard()
                }
            } label: {
                Label("Дальше", systemImage: "arrow.right")
                    .labelStyle(TrailingIconLabelStyle())
            }
            .buttonStyle(InkButtonStyle(filled: true))
        }
    }

    // MARK: Tip

    private var widgetTip: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SmallCaps(text: "Как добавить виджет", color: Theme.accent)
                Spacer()
                Button {
                    withAnimation { tipDismissed = true }
                } label: {
                    Image(systemName: "xmark").font(.system(size: 12, weight: .semibold))
                }
                .foregroundStyle(Theme.muted)
            }
            VStack(alignment: .leading, spacing: 6) {
                step(1, "Зажмите экран блокировки и нажмите «Настроить».")
                step(2, "Выберите «Экран блокировки» → поле под часами.")
                step(3, "Найдите Inkwell и добавьте прямоугольный виджет.")
            }
            Text("Карточка меняется сама — каждые \(model.settings.intervalMinutes) мин.")
                .font(.system(size: 13))
                .foregroundStyle(Theme.muted)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Theme.hairline, style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
        )
    }

    private func step(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text("\(n)")
                .font(Theme.display(15))
                .foregroundStyle(Theme.accent)
            Text(text)
                .font(.system(size: 15))
                .foregroundStyle(Theme.ink)
        }
    }

    // MARK: Upcoming

    private var upcomingList: some View {
        VStack(alignment: .leading, spacing: 10) {
            SmallCaps(text: "Дальше по расписанию")
            VStack(spacing: 0) {
                let items = model.upcoming(4)
                ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                    Button {
                        model.openedCard = item.card
                    } label: {
                        HStack(spacing: 14) {
                            Text(item.date, format: .dateTime.hour().minute())
                                .font(.system(size: 13, weight: .medium, design: .monospaced))
                                .foregroundStyle(Theme.muted)
                                .frame(width: 48, alignment: .leading)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.card.headline)
                                    .font(Theme.display(17))
                                    .foregroundStyle(Theme.ink)
                                    .lineLimit(1)
                                Text(item.card.kind == .vocabulary && !model.settings.showTranslation
                                     ? item.card.kind.label.lowercased()
                                     : item.card.gloss)
                                    .font(.system(size: 13))
                                    .foregroundStyle(Theme.muted)
                                    .lineLimit(1)
                            }
                            Spacer()
                            SmallCaps(text: item.card.kind.label, color: Theme.kindColor(item.card.kind), size: 9)
                        }
                        .padding(.vertical, 12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if index < items.count - 1 {
                        Rectangle().fill(Theme.hairline).frame(height: 1)
                    }
                }
            }
        }
    }
}

struct ProgressLine: View {
    let value: Double

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Rectangle().fill(Theme.hairline)
                Rectangle().fill(Theme.accent)
                    .frame(width: geo.size.width * min(max(value, 0), 1))
            }
        }
        .frame(height: 2)
    }
}

struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.title
            configuration.icon
        }
    }
}
