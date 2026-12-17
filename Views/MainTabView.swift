import SwiftUI

struct MainTabView: View {
    let preferredName: String

    var body: some View {
        TabView {
            HomeView(preferredName: preferredName)
                .tabItem { Label("Início", systemImage: "house") }

            HistoryView()
                .tabItem { Label("Histórico", systemImage: "clock.arrow.circlepath") }

            SettingsView()
                .tabItem { Label("Ajustes", systemImage: "slider.horizontal.3") }
        }
        .tint(AppStyle.rose)
    }
}
