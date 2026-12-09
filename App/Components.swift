import SwiftUI

// MARK: - Big card

/// Главная карточка: как страница из словаря.
struct CardView: View {
    let card: Card
    var revealTranslation: Bool = true
    var learned: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                SmallCaps(text: card.kind.label, color: Theme.kindColor(card.kind))
                Text("·").foregroundStyle(Theme.muted)
                SmallCaps(text: tagText)
                Spacer()
                LevelBadge(level: card.level)
            }

            Text(card.headline)
                .font(Theme.display(card.kind == .grammar ? 30 : 38))
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)

            switch card.kind {
            case .vocabulary:
                Text(revealTranslation ? card.gloss : "• • •")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(revealTranslation ? Theme.accent : Theme.muted)
            case .grammar:
                VStack(alignment: .leading, spacing: 8) {
                    Text(card.gloss)
                        .font(.system(size: 16, weight: .semibold, design: .monospaced))
                        .foregroundStyle(Theme.ink)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(Theme.highlight, in: RoundedRectangle(cornerRadius: 6))
                    Text(card.note)
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.muted)
                }
            case .verb:
                VerbForms(card: card)
                Text(card.note)
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(Theme.accent)
            }

            Rule()

            VStack(alignment: .leading, spacing: 4) {
                Text(card.example)
                    .font(Theme.serif(19))
                    .italic()
                    .foregroundStyle(Theme.ink)
                if revealTranslation {
                    Text(card.exampleRu)
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.muted)
                }
            }

            if !card.hint.isEmpty {
                HStack(alignment: .top, spacing: 8) {
                    Text("✎").foregroundStyle(Theme.accent)
                    Text(card.hint)
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.muted)
                }
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card)
        .overlay(alignment: .topTrailing) {
            if learned {
                Text("выучено")
                    .font(Theme.label(10))
                    .tracking(1)
                    .foregroundStyle(Theme.levelColor(.a2))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .overlay(RoundedRectangle(cornerRadius: 3).stroke(Theme.levelColor(.a2), lineWidth: 1))
                    .rotationEffect(.degrees(-6))
                    .offset(x: -18, y: -10)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.hairline, lineWidth: 1))
    }

    private var tagText: String {
        card.kind == .verb ? "irregular" : card.tag
    }
}

struct VerbForms: View {
    let card: Card

    var body: some View {
        HStack(spacing: 0) {
            column("V1", card.headline)
            divider
            column("V2", card.past)
            divider
            column("V3", card.participle)
        }
        .padding(.vertical, 10)
        .background(Theme.highlight, in: RoundedRectangle(cornerRadius: 8))
    }

    private var divider: some View {
        Rectangle().fill(Theme.hairline).frame(width: 1, height: 34)
    }

    private func column(_ label: String, _ value: String) -> some View {
        VStack(spacing: 3) {
            SmallCaps(text: label, size: 9)
            Text(value)
                .font(Theme.display(17))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Small pieces

struct LevelBadge: View {
    let level: Level

    var body: some View {
        Text(level.rawValue)
            .font(Theme.label(11))
            .foregroundStyle(Theme.levelColor(level))
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .overlay(Capsule().stroke(Theme.levelColor(level), lineWidth: 1))
    }
}

/// Тонкая линия с ромбиком посередине — типографский разделитель.
struct Rule: View {
    var body: some View {
        HStack(spacing: 8) {
            Rectangle().fill(Theme.hairline).frame(height: 1)
            Text("◆").font(.system(size: 6)).foregroundStyle(Theme.hairline)
            Rectangle().fill(Theme.hairline).frame(height: 1)
        }
    }
}

struct SectionTitle: View {
    let title: String
    var caption: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(Theme.display(22))
                .foregroundStyle(Theme.ink)
            if let caption {
                Text(caption)
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Кнопка-«ярлык» в стиле приложения: обводка, без заливки и градиентов.
struct InkButtonStyle: ButtonStyle {
    var filled = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(filled ? Theme.card : Theme.ink)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(filled ? Theme.ink : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(filled ? Color.clear : Theme.hairline, lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

// MARK: - Lock screen preview

/// Мини-макет экрана блокировки, чтобы было видно, как выглядит виджет.
struct LockScreenPreview: View {
    let card: Card
    let showTranslation: Bool
    let now: Date

    var body: some View {
        VStack(spacing: 6) {
            Text(now, format: .dateTime.weekday(.wide).day().month(.wide))
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.85))
            Text(now, format: .dateTime.hour().minute())
                .font(.system(size: 64, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.92))
                .monospacedDigit()

            VStack(alignment: .leading, spacing: 1) {
                HStack(alignment: .firstTextBaseline) {
                    Text(card.headline)
                        .font(.system(size: 17, weight: .bold, design: .serif))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Spacer()
                    Text(card.level.rawValue)
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .opacity(0.7)
                }
                Text(secondLine)
                    .font(.system(size: 13, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(card.kind == .verb && showTranslation ? card.note : card.example)
                    .font(.system(size: 12, design: .serif))
                    .italic(card.kind != .verb)
                    .opacity(0.7)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(Color.white)
            .padding(10)
            .frame(width: 176, alignment: .leading)
            .background(Color.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 12))
        }
        .padding(.vertical, 22)
        .frame(maxWidth: .infinity)
        .background(
            ZStack {
                Color(red: 0.16, green: 0.20, blue: 0.24)
                // Мягкая «фотография»: два пятна света, без кислотных градиентов.
                Circle().fill(Color(red: 0.55, green: 0.42, blue: 0.30).opacity(0.55))
                    .frame(width: 260).blur(radius: 70).offset(x: -90, y: 90)
                Circle().fill(Color(red: 0.30, green: 0.42, blue: 0.50).opacity(0.6))
                    .frame(width: 220).blur(radius: 60).offset(x: 110, y: -70)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }

    private var secondLine: String {
        switch card.kind {
        case .vocabulary: return showTranslation ? card.gloss : "перевод — в приложении"
        case .grammar, .verb: return card.gloss
        }
    }
}
