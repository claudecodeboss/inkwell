import SwiftUI

struct CardDetailView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let card: Card

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    SmallCaps(text: card.kind.label)
                    Spacer()
                    Button("Готово") { dismiss() }
                        .font(.system(size: 15, weight: .semibold))
                }
                .padding(.top, 18)

                CardView(card: card, revealTranslation: true, learned: model.isLearned(card))

                Button(model.isLearned(card) ? "Убрать из выученных" : "Отметить как выученное") {
                    model.toggleLearned(card)
                }
                .buttonStyle(InkButtonStyle(filled: !model.isLearned(card)))

                Text(model.settings.hideLearned
                     ? "Выученные карточки больше не появляются на экране блокировки."
                     : "Выученные карточки всё равно показываются — это можно изменить в настройках.")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Theme.paper.ignoresSafeArea())
    }
}
