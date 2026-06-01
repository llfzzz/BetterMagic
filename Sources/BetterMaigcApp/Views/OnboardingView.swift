import AppKit
import BetterMaigcCore
import SwiftUI

struct OnboardingHostView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismissWindow) private var dismissWindow

    var body: some View {
        if model.profile.didCompleteOnboarding {
            Color.clear
                .frame(width: 1, height: 1)
                .task {
                    dismissWindow(id: "onboarding")
                }
        } else {
            OnboardingView()
                .task {
                    NSApp.activate(ignoringOtherApps: true)
                }
        }
    }
}

struct OnboardingView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismissWindow) private var dismissWindow
    @State private var step = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            ProgressView(value: Double(step + 1), total: 4)
            Group {
                switch step {
                case 0:
                    welcome
                case 1:
                    permission
                case 2:
                    device
                default:
                    completed
                }
            }
            Spacer()
            HStack {
                if step > 0 {
                    Button("上一步") { step -= 1 }
                }
                Spacer()
                if step < 3 {
                    Button("下一步") { step += 1 }
                        .buttonStyle(.borderedProminent)
                } else {
                    Button("开始使用") {
                        model.completeOnboarding()
                        dismissWindow(id: "onboarding")
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .padding(28)
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("让 Magic Mouse 更顺手")
                .font(.largeTitle.bold())
            Text("BetterMaigc 在本机内存中识别触点轨迹，为 Magic Mouse 增加五种低误触手势。触点轨迹不会上传，也不会写入磁盘。")
                .foregroundStyle(.secondary)
            Label("官网直接分发工具，不通过 Mac App Store 安装", systemImage: "shippingbox")
        }
    }

    private var permission: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("授予辅助功能权限")
                .font(.title.bold())
            Text("该权限用于合成中键与快捷键。未授权时，BetterMaigc 不会执行任何手势动作。")
                .foregroundStyle(.secondary)
            StatusLabel(
                title: model.accessibilityTrusted ? "已授权" : "尚未授权",
                isPositive: model.accessibilityTrusted
            )
            HStack {
                Button("请求权限") { model.requestAccessibility() }
                Button("打开系统设置") { model.openAccessibilitySettings() }
            }
        }
    }

    private var device: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("检查 Magic Mouse")
                .font(.title.bold())
            Text("首版正式支持 Lightning 与 USB-C 充电款。连接鼠标后，状态会自动刷新。")
                .foregroundStyle(.secondary)
            StatusLabel(
                title: model.statusTitle,
                isPositive: {
                    if case .listening = model.adapterStatus { return true }
                    return false
                }()
            )
            Button("重新检测") { model.restartAdapter() }
        }
    }

    private var completed: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("设置完成")
                .font(.title.bold())
            Text("BetterMaigc 将常驻菜单栏。你可以随时暂停增强功能或调整手势映射。")
                .foregroundStyle(.secondary)
            ForEach(GestureID.allCases, id: \.self) {
                Label($0.displayName, systemImage: $0.symbolName)
            }
        }
    }
}
