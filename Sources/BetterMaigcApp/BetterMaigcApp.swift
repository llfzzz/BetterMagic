import SwiftUI

@main
struct BetterMaigcApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup("欢迎使用 BetterMaigc", id: "onboarding") {
            OnboardingHostView()
                .environmentObject(model)
        }
        .defaultSize(width: 620, height: 430)

        MenuBarExtra {
            MenuContentView()
                .environmentObject(model)
        } label: {
            Image(systemName: model.menuBarSymbol)
        }

        Window("BetterMaigc 设置", id: "settings") {
            SettingsRootView()
                .environmentObject(model)
        }
        .defaultSize(width: 820, height: 560)
    }
}
