import SwiftUI

struct MenuContentView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.openWindow) private var openWindow
    private let windowPresenter = ApplicationWindowPresenter()

    var body: some View {
        Text(model.statusTitle)
        if !model.accessibilityTrusted {
            Text("需要辅助功能权限")
            Button("打开辅助功能设置") {
                model.openAccessibilitySettings()
            }
        }
        Divider()
        Toggle(
            "暂停增强功能",
            isOn: Binding(
                get: { model.profile.isPaused },
                set: model.setPaused
            )
        )
        Button("打开设置") {
            openWindow(id: "settings")
            windowPresenter.present(windowTitled: "BetterMaigc 设置")
        }
        if !model.profile.didCompleteOnboarding {
            Button("完成首次设置") {
                openWindow(id: "onboarding")
            }
        }
        Button("重新检测设备") {
            model.restartAdapter()
        }
        Divider()
        Button("退出 BetterMaigc") {
            NSApplication.shared.terminate(nil)
        }
    }
}
