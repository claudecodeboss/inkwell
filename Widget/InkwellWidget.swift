import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Configuration (настраивается прямо в редакторе виджета)

enum WidgetSource: String, AppEnum {
    case app, vocabulary, grammar, verbs, mix

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Что показывать"
    static var caseDisplayRepresentations: [WidgetSource: DisplayRepresentation] = [
        .app: "Как в приложении",
        .vocabulary: "Слова",
        .grammar: "Правила",
        .verbs: "Неправильные глаголы",
        .mix: "Микс"
    ]

    var track: Track? {
        switch self {
        case .app: return nil
        case .vocabulary: return .vocabulary
        case .grammar: return .grammar
        case .verbs: return .verbs
        case .mix: return .mix
        }
    }
}

enum WidgetLevel: String, AppEnum {
    case app, a2, b1, b2

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Уровень"
    static var caseDisplayRepresentations: [WidgetLevel: DisplayRepresentation] = [
        .app: "Как в приложении",
        .a2: "A2",
        .b1: "B1",
        .b2: "B2"
    ]

    var level: Level? {
        switch self {
        case .app: return nil
        case .a2: return .a2
        case .b1: return .b1
        case .b2: return .b2
        }
    }
}

struct InkwellConfigIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Inkwell"
    static var description = IntentDescription("Слова, правила и неправильные глаголы на экране блокировки.")

    @Parameter(title: "Что показывать", default: .app)
    var source: WidgetSource

    @Parameter(title: "Уровень", default: .app)
    var level: WidgetLevel

    init() {}
}

// MARK: - Timeline

struct CardEntry: TimelineEntry {
    let date: Date
    let card: Card
    let showTranslation: Bool
}

struct Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> CardEntry {
        CardEntry(date: .now, card: .sample, showTranslation: true)
    }

    func snapshot(for configuration: InkwellConfigIntent, in context: Context) async -> CardEntry {
        let settings = resolvedSettings(configuration)
        let card = Rotation.card(at: .now, settings: settings) ?? .sample
        return CardEntry(date: .now, card: card, showTranslation: settings.showTranslation)
    }

    func timeline(for configuration: InkwellConfigIntent, in context: Context) async -> Timeline<CardEntry> {
        let settings = resolvedSettings(configuration)
        let interval = settings.intervalMinutes
        let now = Date()
        let first = Rotation.slot(for: now, intervalMinutes: interval)
        // Примерно на 12 часов вперёд, но не больше 48 карточек.
        let count = min(48, max(6, (12 * 60) / max(interval, 1)))

        var entries: [CardEntry] = []
        for i in 0..<count {
            let slot = first + i
            let date = i == 0 ? now : Rotation.slotStart(slot, intervalMinutes: interval)
            let card = Rotation.card(step: slot + settings.offset, settings: settings) ?? .sample
            entries.append(CardEntry(date: date, card: card, showTranslation: settings.showTranslation))
        }
        return Timeline(entries: entries, policy: .atEnd)
    }

    private func resolvedSettings(_ configuration: InkwellConfigIntent) -> StudySettings {
        var settings = StudySettings.load()
        if let track = configuration.source.track { settings.track = track }
        if let level = configuration.level.level { settings.level = level }
        return settings
    }
}

// MARK: - Widget

struct InkwellWidget: Widget {
    let kind = "InkwellWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: InkwellConfigIntent.self, provider: Provider()) { entry in
            InkwellWidgetView(entry: entry)
        }
        .configurationDisplayName("Inkwell")
        .description("Новая карточка каждые 15–240 минут.")
        .supportedFamilies([
            .accessoryRectangular,
            .accessoryInline,
            .accessoryCircular,
            .systemSmall,
            .systemMedium
        ])
    }
}

@main
struct InkwellWidgetBundle: WidgetBundle {
    var body: some Widget {
        InkwellWidget()
    }
}

// MARK: - Views

struct InkwellWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: CardEntry

    var body: some View {
        content
            .widgetURL(URL(string: "inkwell://card/\(entry.card.id)"))
            .containerBackground(for: .widget) {
                switch family {
                case .systemSmall, .systemMedium:
                    Theme.card
                case .accessoryCircular:
                    AccessoryWidgetBackground()
                default:
                    Color.clear
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryInline:
            InlineView(card: entry.card, showTranslation: entry.showTranslation)
        case .accessoryCircular:
            CircularView(card: entry.card)
        case .accessoryRectangular:
            RectangularView(card: entry.card, showTranslation: entry.showTranslation)
        case .systemMedium:
            HomeCardView(card: entry.card, showTranslation: entry.showTranslation, roomy: true)
        default:
            HomeCardView(card: entry.card, showTranslation: entry.showTranslation, roomy: false)
        }
    }
}

// MARK: Lock screen

private struct InlineView: View {
    let card: Card
    let showTranslation: Bool

    var body: some View {
        switch card.kind {
        case .vocabulary:
            Text(showTranslation ? "\(card.headline) — \(card.gloss)" : card.headline)
        case .grammar:
            Text("\(card.headline): \(card.gloss)")
        case .verb:
            Text("\(card.headline) · \(card.gloss)")
        }
    }
}

private struct CircularView: View {
    let card: Card

    var body: some View {
        VStack(spacing: 0) {
            Text(card.level.rawValue)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(.secondary)
            Text(card.kind == .grammar ? shortRule : card.headline)
                .font(.system(size: 13, weight: .semibold, design: .serif))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.5)
                .widgetAccentable()
        }
        .padding(4)
    }

    /// «Present Perfect Continuous» → «PPC», «Passive Voice» → «Passive».
    private var shortRule: String {
        let words = card.headline.split(separator: " ")
        if words.count >= 3 { return words.compactMap { $0.first }.map(String.init).joined() }
        return String(words.first ?? "")
    }
}

private struct RectangularView: View {
    let card: Card
    let showTranslation: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(card.headline)
                    .font(.system(size: card.kind == .grammar ? 15 : 17, weight: .bold, design: .serif))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .widgetAccentable()
                Spacer(minLength: 2)
                Text(card.level.rawValue)
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(.secondary)
            }

            switch card.kind {
            case .vocabulary:
                Text(showTranslation ? card.gloss : "перевод — в приложении")
                    .font(.system(size: 13, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(card.example)
                    .font(.system(size: 12, design: .serif))
                    .italic()
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            case .grammar:
                Text(card.gloss)
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(card.example)
                    .font(.system(size: 12, design: .serif))
                    .italic()
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            case .verb:
                Text(card.gloss)
                    .font(.system(size: 15, weight: .semibold, design: .serif))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(showTranslation ? card.note : card.example)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: Home screen

private struct HomeCardView: View {
    let card: Card
    let showTranslation: Bool
    let roomy: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: roomy ? 6 : 4) {
            HStack {
                SmallCaps(text: card.kind.label, color: Theme.kindColor(card.kind), size: 10)
                Spacer()
                SmallCaps(text: card.level.rawValue, color: Theme.levelColor(card.level), size: 10)
            }

            Spacer(minLength: 0)

            Text(card.headline)
                .font(Theme.display(roomy ? 26 : 21))
                .foregroundStyle(Theme.ink)
                .lineLimit(2)
                .minimumScaleFactor(0.6)

            if card.kind == .grammar {
                Text(card.gloss)
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundStyle(Theme.accent)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
            } else if showTranslation || card.kind == .verb {
                Text(card.gloss)
                    .font(.system(size: roomy ? 15 : 13, weight: .medium))
                    .foregroundStyle(Theme.accent)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
            }

            if roomy {
                Rectangle().fill(Theme.hairline).frame(height: 1).padding(.vertical, 2)
                Text(card.example)
                    .font(Theme.serif(13))
                    .italic()
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if showTranslation {
                    Text(card.exampleRu)
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
        }
    }
}
