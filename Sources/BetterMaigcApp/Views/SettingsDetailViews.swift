import AppKit
import BetterMaigcCore
import SwiftUI
import UniformTypeIdentifiers

struct OverviewView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        SettingsPage(title: "概览", subtitle: "Magic Mouse 增强状态") {
            GroupBox {
                VStack(alignment: .leading, spacing: 10) {
                    StatusLabel(
                        title: model.statusTitle,
                        isPositive: {
                            if case .listening = model.adapterStatus { return true }
                            return false
                        }()
                    )
                    StatusLabel(
                        title: model.accessibilityTrusted ? "辅助功能权限已授权" : "需要辅助功能权限",
                        isPositive: model.accessibilityTrusted
                    )
                    HStack {
                        Button("重新检测设备") { model.restartAdapter() }
                        if !model.accessibilityTrusted {
                            Button("打开辅助功能设置") { model.openAccessibilitySettings() }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            GroupBox("默认开启的稳定五件套") {
                GestureMappingList(bundleID: nil)
            }
        }
    }
}

struct GestureMappingsView: View {
    var body: some View {
        SettingsPage(title: "手势映射", subtitle: "调整全局默认动作") {
            GroupBox {
                GestureMappingList(bundleID: nil)
            }
        }
    }
}

struct ApplicationOverridesView: View {
    @EnvironmentObject private var model: AppModel
    @State private var newBundleID = ""

    var body: some View {
        SettingsPage(title: "应用覆盖", subtitle: "覆盖特定应用中的手势动作") {
            GroupBox("添加应用 Bundle ID") {
                HStack {
                    TextField("例如 com.apple.Safari", text: $newBundleID)
                    Button("添加") {
                        model.addOverride(bundleID: newBundleID)
                        newBundleID = ""
                    }
                }
            }

            ForEach(model.profile.appOverrides.keys.sorted(), id: \.self) { bundleID in
                GroupBox {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(bundleID)
                                .font(.headline)
                            Spacer()
                            Button("移除", role: .destructive) {
                                model.removeOverride(bundleID: bundleID)
                            }
                        }
                        GestureMappingList(bundleID: bundleID)
                    }
                }
            }
        }
    }
}

struct GeneralSettingsView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        SettingsPage(title: "通用", subtitle: "运行方式与更新") {
            GroupBox {
                VStack(alignment: .leading, spacing: 12) {
                    Toggle(
                        "暂停增强功能",
                        isOn: Binding(
                            get: { model.profile.isPaused },
                            set: model.setPaused
                        )
                    )
                    Toggle(
                        "登录时启动 BetterMaigc",
                        isOn: Binding(
                            get: { model.loginAtLaunchEnabled },
                            set: model.setLaunchAtLogin
                        )
                    )
                    Button("手动检查更新") {
                        model.openReleasesPage()
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            GroupBox("本版本更新 · 0.1.0") {
                VStack(alignment: .leading, spacing: 8) {
                    Label("提升 Magic Mouse 三指手势的稳定性", systemImage: "computermouse")
                    Label("优化 Mission Control 与显示桌面动作", systemImage: "rectangle.3.group")
                    Label("修复权限识别和设置窗口置前问题", systemImage: "checkmark.shield")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

struct DiagnosticsView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        SettingsPage(title: "诊断", subtitle: "本地状态，不上传触点数据") {
            GroupBox {
                Grid(alignment: .leading, horizontalSpacing: 20, verticalSpacing: 10) {
                    diagnosticRow("设备状态", model.statusTitle)
                    diagnosticRow("辅助功能权限", model.accessibilityTrusted ? "已授权" : "未授权")
                    diagnosticRow("已接收触点帧", "\(model.receivedFrameCount)")
                    diagnosticRow("最近一帧触点数", "\(model.lastTouchCount)")
                    diagnosticRow("最大触点数", "\(model.maximumTouchCountSeen)")
                    diagnosticRow("已识别手势", "\(model.recognizedGestureCount)")
                    diagnosticRow(
                        "最近识别手势",
                        model.lastRecognizedGesture?.displayName ?? "暂无"
                    )
                    diagnosticRow("已执行动作", "\(model.executedActionCount)")
                    diagnosticRow(
                        "最近执行动作",
                        model.lastExecutedAction?.displayName ?? "暂无"
                    )
                    diagnosticRow("最近错误", model.lastError ?? "暂无")
                    diagnosticRow("配置目录", ProfileStore.defaultDirectoryURL.path)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack {
                Button("重置诊断") { model.resetDiagnostics() }
                Button("重新检测设备") { model.restartAdapter() }
            }
        }
    }

    private func diagnosticRow(_ title: String, _ value: String) -> some View {
        GridRow {
            Text(title)
                .foregroundStyle(.secondary)
            Text(value)
                .textSelection(.enabled)
        }
    }
}

struct GestureMappingList: View {
    @EnvironmentObject private var model: AppModel
    let bundleID: String?

    var body: some View {
        VStack(spacing: 0) {
            ForEach(GestureID.allCases, id: \.self) { gesture in
                HStack {
                    Label(gesture.displayName, systemImage: gesture.symbolName)
                    Spacer()
                    GestureActionMenu(
                        action: action(for: gesture),
                        onSelect: {
                            model.updateMapping(
                                gesture: gesture,
                                action: $0,
                                bundleID: bundleID
                            )
                        }
                    )
                }
                .padding(.vertical, 9)
                if gesture != GestureID.allCases.last {
                    Divider()
                }
            }
        }
    }

    private func action(for gesture: GestureID) -> GestureAction {
        if let bundleID, let action = model.profile.appOverrides[bundleID]?[gesture] {
            return action
        }
        return model.profile.globalMappings[gesture] ?? .disabled
    }
}

struct GestureActionMenu: View {
    let action: GestureAction
    let onSelect: (GestureAction) -> Void

    var body: some View {
        Menu(action.displayName) {
            Button("禁用") { onSelect(.disabled) }
            Button("中键点击") { onSelect(.middleClick) }
            Divider()
            Button("上一个标签页") { onSelect(.shortcut(.previousTab)) }
            Button("下一个标签页") { onSelect(.shortcut(.nextTab)) }
            ForEach(SystemAction.allCases, id: \.self) { systemAction in
                Button(systemAction.displayName) { onSelect(.system(systemAction)) }
            }
            Divider()
            ShortcutRecorderButton(onRecord: { onSelect(.shortcut($0)) })
            ApplicationPickerButton(onSelect: { onSelect(.launchApp(bundleID: $0)) })
        }
        .frame(width: 170, alignment: .trailing)
    }
}

struct ShortcutRecorderButton: View {
    let onRecord: (KeyChord) -> Void
    @State private var isRecording = false
    @State private var monitor: Any?

    var body: some View {
        Button(isRecording ? "请按下快捷键…" : "录制自定义快捷键") {
            startRecording()
        }
        .onDisappear {
            stopRecording()
        }
    }

    private func startRecording() {
        stopRecording()
        isRecording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            onRecord(
                KeyChord(
                    keyCode: event.keyCode,
                    modifiers: event.modifierFlags.keyModifiers
                )
            )
            stopRecording()
            return nil
        }
    }

    private func stopRecording() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
        isRecording = false
    }
}

struct ApplicationPickerButton: View {
    let onSelect: (String) -> Void

    var body: some View {
        Button("选择要打开的应用…") {
            let panel = NSOpenPanel()
            panel.allowedContentTypes = [.application]
            panel.allowsMultipleSelection = false
            panel.directoryURL = URL(fileURLWithPath: "/Applications")
            guard panel.runModal() == .OK,
                  let url = panel.url,
                  let bundleID = Bundle(url: url)?.bundleIdentifier
            else {
                return
            }
            onSelect(bundleID)
        }
    }
}

struct SettingsPage<Content: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let content: Content

    init(
        title: String,
        subtitle: String,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(title)
                    .font(.largeTitle.bold())
                Text(subtitle)
                    .foregroundStyle(.secondary)
                content
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct StatusLabel: View {
    let title: String
    let isPositive: Bool

    var body: some View {
        Label(
            title,
            systemImage: isPositive ? "checkmark.circle.fill" : "info.circle.fill"
        )
        .foregroundStyle(isPositive ? .green : .orange)
    }
}

extension GestureID {
    var displayName: String {
        switch self {
        case .threeFingerTap: "三指轻点"
        case .swipeLeft: "三指左滑"
        case .swipeRight: "三指右滑"
        case .swipeUp: "三指上滑"
        case .swipeDown: "三指下滑"
        }
    }

    var symbolName: String {
        switch self {
        case .threeFingerTap: "hand.tap"
        case .swipeLeft: "arrow.left"
        case .swipeRight: "arrow.right"
        case .swipeUp: "arrow.up"
        case .swipeDown: "arrow.down"
        }
    }
}

extension SystemAction {
    var displayName: String {
        switch self {
        case .missionControl: "Mission Control"
        case .showDesktop: "显示桌面"
        case .applicationSwitcher: "切换应用"
        case .minimizeWindow: "最小化窗口"
        case .closeWindow: "关闭窗口"
        case .playPause: "播放 / 暂停"
        case .volumeUp: "增大音量"
        case .volumeDown: "减小音量"
        }
    }
}

extension GestureAction {
    var displayName: String {
        switch self {
        case .disabled: "禁用"
        case .middleClick: "中键点击"
        case let .system(action): action.displayName
        case let .shortcut(chord): chord.displayName
        case let .launchApp(bundleID): "打开 \(bundleID)"
        }
    }
}

extension KeyChord {
    var displayName: String {
        let prefix = modifiers
            .sorted(by: { $0.rawValue < $1.rawValue })
            .map(\.symbol)
            .joined()
        return prefix + keyCodeDisplayName
    }

    private var keyCodeDisplayName: String {
        switch keyCode {
        case 48: "Tab"
        case 103: "F11"
        case 126: "↑"
        default: "Key \(keyCode)"
        }
    }
}

private extension KeyModifier {
    var symbol: String {
        switch self {
        case .command: "⌘"
        case .control: "⌃"
        case .option: "⌥"
        case .shift: "⇧"
        }
    }
}

private extension NSEvent.ModifierFlags {
    var keyModifiers: Set<KeyModifier> {
        var result = Set<KeyModifier>()
        if contains(.command) { result.insert(.command) }
        if contains(.control) { result.insert(.control) }
        if contains(.option) { result.insert(.option) }
        if contains(.shift) { result.insert(.shift) }
        return result
    }
}
