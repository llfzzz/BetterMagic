import SwiftUI

struct MenuContentView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.openWindow) private var openWindow
    private let windowPresenter = ApplicationWindowPresenter()

    var body: some View {
        Button("打开设置") {
            openWindow(id: "settings")
            windowPresenter.present(windowTitled: "BetterMaigc 设置")
        }
        if !model.profile.didCompleteOnboarding {
            Button("完成首次设置") {
                openWindow(id: "onboarding")
            }
        }
        Button("检查更新") {
            model.openReleasesPage()
        }
        Divider()
        Button("退出 BetterMaigc") {
            NSApplication.shared.terminate(nil)
        }
    }
}
