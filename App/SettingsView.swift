import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 34) {
                    Text("Настройки")
                        .font(Theme.display(34))
                        .foregroundStyle(Theme.ink)
                        .padding(.top, 12)

                    trackSection
                    levelSection
                    difficultySection
                    if model.settings.track == .vocabulary || model.settings.track == .mix {
                        formatSection
                    }
                    lockScreenSection
                    learnedSection
                    aboutSection
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
            .background(Theme.paper.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    // MARK: Track

    private var trackSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Что учим", caption: "Что будет появляться на экране блокировки")
            VStack(spacing: 0) {
                ForEach(Track.allCases) { track in
                    OptionRow(
                        title: track.title,
                        subtitle: track.subtitle,
                        selected: model.settings.track == track
                    ) { model.settings.track = track }
                    if track != Track.allCases.last {
                        Rectangle().fill(Theme.hairline).frame(height: 1).padding(.leading, 40)
                    }
                }
            }
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.hairline, lineWidth: 1))
        }
    }

    // MARK: Level

    private var levelSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Уровень")
            HStack(spacing: 10) {
                ForEach(Level.allCases) { level in
                    let selected = model.settings.level == level
                    Button {
                        model.settings.level = level
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(level.rawValue)
                                .font(Theme.display(28))
                                .foregroundStyle(selected ? Theme.card : Theme.levelColor(level))
                            Text(level.blurb)
                                .font(.system(size: 12))
                                .foregroundStyle(selected ? Theme.card.opacity(0.85) : Theme.muted)
                                .lineLimit(2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, minHeight: 92, alignment: .topLeading)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(selected ? Theme.levelColor(level) : Theme.card)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(selected ? Color.clear : Theme.hairline, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: Difficulty

    private var difficultySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Сложность", caption: "Насколько широко брать материал вокруг уровня")
            VStack(spacing: 0) {
                ForEach(Difficulty.allCases) { difficulty in
                    OptionRow(
                        title: difficulty.title,
                        subtitle: difficulty.subtitle,
                        selected: model.settings.difficulty == difficulty
                    ) { model.settings.difficulty = difficulty }
                    if difficulty != Difficulty.allCases.last {
                        Rectangle().fill(Theme.hairline).frame(height: 1).padding(.leading, 40)
                    }
                }
            }
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.hairline, lineWidth: 1))

            if model.settings.difficulty == .stretch && model.settings.level == .b2 {
                Text("B2 — последний уровень в приложении, поэтому «вызов» здесь равен вашему уровню.")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.muted)
            }
        }
    }

    // MARK: Format

    private var formatSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Словарь", caption: "Отдельные слова, устойчивые фразы или всё вместе")
            Picker("Формат", selection: $model.settings.wordFormat) {
                ForEach(WordFormat.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
        }
    }

    // MARK: Lock screen

    private var lockScreenSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Экран блокировки")

            VStack(alignment: .leading, spacing: 10) {
                Text("Менять карточку каждые")
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.ink)
                Picker("Интервал", selection: $model.settings.intervalMinutes) {
                    ForEach(StudySettings.intervalOptions, id: \.self) { minutes in
                        Text(minutes < 60 ? "\(minutes) мин" : "\(minutes / 60) ч").tag(minutes)
                    }
                }
                .pickerStyle(.segmented)
                Text("iOS сама решает, когда обновлять виджеты, поэтому возможна задержка в пару минут.")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.muted)
            }

            ToggleRow(
                title: "Показывать перевод",
                subtitle: "Выключите, чтобы проверять себя: перевод будет только в приложении",
                isOn: $model.settings.showTranslation
            )
        }
    }

    // MARK: Learned

    private var learnedSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Выученное")
            ToggleRow(
                title: "Не показывать выученное",
                subtitle: "Карточки с отметкой «Знаю» уходят из ротации",
                isOn: $model.settings.hideLearned
            )
            Button("Сбросить выученное (\(model.settings.learned.count))") {
                confirmReset = true
            }
            .buttonStyle(InkButtonStyle())
            .disabled(model.settings.learned.isEmpty)
            .confirmationDialog("Все карточки снова будут новыми.", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Сбросить", role: .destructive) { model.resetLearned() }
            }
        }
    }

    // MARK: About

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Rule()
            let store = model.store
            Text("\(store.vocabulary.count) слов и фраз · \(store.grammar.count) правил · \(store.verbs.count) глаголов")
                .font(.system(size: 13))
                .foregroundStyle(Theme.muted)
            if !StudySettings.isSharedWithWidget {
                Text("Виджет не видит настройки приложения (так бывает при установке через Sideloadly). Зажмите виджет → «Изменить виджет» и выберите раздел и уровень прямо там.")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.accent)
            }
        }
    }
}

// MARK: - Rows

struct OptionRow: View {
    let title: String
    let subtitle: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 14) {
                ZStack {
                    Circle().stroke(selected ? Theme.accent : Theme.hairline, lineWidth: 1.5)
                    if selected {
                        Circle().fill(Theme.accent).padding(4)
                    }
                }
                .frame(width: 18, height: 18)
                .padding(.top, 2)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 16, weight: selected ? .semibold : .regular))
                        .foregroundStyle(Theme.ink)
                    Text(subtitle)
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.muted)
                }
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct ToggleRow: View {
    let title: String
    let subtitle: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 16))
                    .foregroundStyle(Theme.ink)
                Text(subtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.muted)
            }
        }
        .tint(Theme.accent)
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.hairline, lineWidth: 1))
    }
}
