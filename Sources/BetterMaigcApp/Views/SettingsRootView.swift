import SwiftUI

struct SettingsRootView: View {
    @EnvironmentObject private var model: AppModel
    @State private var selection: SettingsSection? = .overview

    var body: some View {
        NavigationSplitView {
            List(SettingsSection.allCases, selection: $selection) {
                Label($0.title, systemImage: $0.symbol)
                    .tag($0)
            }
            .navigationTitle("BetterMaigc")
        } detail: {
            switch selection ?? .overview {
            case .overview:
                OverviewView()
            case .gestures:
                GestureMappingsView()
            case .applications:
                ApplicationOverridesView()
            case .general:
                GeneralSettingsView()
            case .diagnostics:
                DiagnosticsView()
            }
        }
        .alert(
            "BetterMaigc",
            isPresented: Binding(
                get: { model.lastError != nil },
                set: { if !$0 { model.clearLastError() } }
            )
        ) {
            if !model.accessibilityTrusted {
                Button("打开辅助功能设置") {
                    model.openAccessibilitySettings()
                }
            }
            Button("好") { model.clearLastError() }
        } message: {
            Text(model.lastError ?? "")
        }
    }
}

private enum SettingsSection: String, CaseIterable, Identifiable {
    case overview
    case gestures
    case applications
    case general
    case diagnostics

    var id: Self { self }

    var title: String {
        switch self {
        case .overview: "概览"
        case .gestures: "手势映射"
        case .applications: "应用覆盖"
        case .general: "通用"
        case .diagnostics: "诊断"
        }
    }

    var symbol: String {
        switch self {
        case .overview: "computermouse"
        case .gestures: "hand.draw"
        case .applications: "app.badge"
        case .general: "gearshape"
        case .diagnostics: "stethoscope"
        }
    }
}
