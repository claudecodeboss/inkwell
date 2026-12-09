import SwiftUI

@main
struct InkwellApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .tint(Theme.accent)
                .environment(\.locale, Locale(identifier: "ru_RU"))
                .onOpenURL { model.handle(url: $0) }
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var model: AppModel
    private let ticker = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    var body: some View {
        TabView(selection: $model.selectedTab) {
            TodayView()
                .tabItem { Label("Сегодня", systemImage: "rectangle.on.rectangle") }
                .tag(AppModel.Tab.today)
            LibraryView()
                .tabItem { Label("Библиотека", systemImage: "books.vertical") }
                .tag(AppModel.Tab.library)
            SettingsView()
                .tabItem { Label("Настройки", systemImage: "slider.horizontal.3") }
                .tag(AppModel.Tab.settings)
        }
        .sheet(item: $model.openedCard) { card in
            CardDetailView(card: card)
                .environmentObject(model)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .onReceive(ticker) { date in
            model.now = date
        }
    }
}
