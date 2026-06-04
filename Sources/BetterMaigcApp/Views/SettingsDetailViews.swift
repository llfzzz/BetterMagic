import AppKit
import BetterMaigcCore
import SwiftUI
import UniformTypeIdentifiers

struct HomeView: View {
    var body: some View {
        SettingsPage(title: "首页", subtitle: "更多功能即将加入") {
            EmptyView()
        }
    }
}

struct GestureMappingsView: View {
    var body: some View {
        SettingsPage(title: "手势映射", subtitle: "添加并配置你需要的手势") {
            GestureMappingEditor(bundleID: nil)
        }
    }
}

struct ApplicationOverridesView: View {
    @EnvironmentObject private var model: AppModel
    @State private var newBundleID = ""

    var body: some View {
        SettingsPage(title: "应用覆盖", subtitle: "为特定应用配置不同的手势动作") {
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
                            Button("移除应用", role: .destructive) {
                                model.removeOverride(bundleID: bundleID)
                            }
                        }
                        GestureMappingEditor(bundleID: bundleID)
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
                    Label("支持按需添加 Magic Mouse 三指手势", systemImage: "hand.draw")
                    Label("应用覆盖会继承未单独配置的全局动作", systemImage: "app.badge")
                    Label("修复自定义快捷键录制流程", systemImage: "keyboard")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

struct GestureMappingEditor: View {
    @EnvironmentObject private var model: AppModel
    let bundleID: String?
    @State private var shortcutRecordingGesture: GestureID?

    var body: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(bundleID == nil ? "已添加的手势" : "应用专属手势")
                        .font(.headline)
                    Spacer()
                    addGestureMenu
                }

                if configuredGestures.isEmpty {
                    ContentUnavailableView(
                        "尚未添加任何手势",
                        systemImage: "hand.draw",
                        description: Text(emptyDescription)
                    )
                    .frame(maxWidth: .infinity, minHeight: 150)
                } else {
                    VStack(spacing: 0) {
                        ForEach(configuredGestures) { gesture in
                            mappingRow(for: gesture)
                            if gesture != configuredGestures.last {
                                Divider()
                            }
                        }
                    }
                }

                if bundleID != nil {
                    Text("未单独添加的手势会继续使用全局设置。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .sheet(item: $shortcutRecordingGesture) { gesture in
            ShortcutRecorderSheet(
                onRecord: {
                    model.updateMapping(
                        gesture: gesture,
                        action: .shortcut($0),
                        bundleID: bundleID
                    )
                    shortcutRecordingGesture = nil
                },
                onCancel: {
                    shortcutRecordingGesture = nil
                }
            )
        }
    }

    private var mappings: [GestureID: GestureAction] {
        if let bundleID {
            return model.profile.appOverrides[bundleID] ?? [:]
        }
        return model.profile.globalMappings
    }

    private var configuredGestures: [GestureID] {
        mappings.keys.sorted { $0.sortOrder < $1.sortOrder }
    }

    private var availableGestures: [GestureID] {
        GestureID.allCases.filter { mappings[$0] == nil }
    }

    private var emptyDescription: String {
        bundleID == nil
            ? "从三指操作中选择手势并为它绑定动作。"
            : "添加差异项，或保持空白以完全继承全局设置。"
    }

    private var addGestureMenu: some View {
        Menu {
            Button("二指操作（暂未支持）") {}
                .disabled(true)
            Menu("三指操作") {
                if availableGestures.isEmpty {
                    Text("已全部添加")
                } else {
                    ForEach(availableGestures) { gesture in
                        Menu(gesture.displayName) {
                            GestureActionButtons(
                                allowDisable: bundleID != nil,
                                onSelect: {
                                    model.updateMapping(
                                        gesture: gesture,
                                        action: $0,
                                        bundleID: bundleID
                                    )
                                },
                                onRequestShortcutRecording: {
                                    shortcutRecordingGesture = gesture
                                }
                            )
                        }
                    }
                }
            }
            Button("四指操作（暂未支持）") {}
                .disabled(true)
        } label: {
            Label("添加手势", systemImage: "plus")
        }
        .menuStyle(.button)
        .buttonStyle(.borderedProminent)
    }

    private func mappingRow(for gesture: GestureID) -> some View {
        HStack {
            Label(gesture.displayName, systemImage: gesture.symbolName)
            Spacer()
            GestureActionMenu(
                action: mappings[gesture] ?? .disabled,
                allowDisable: bundleID != nil,
                onSelect: {
                    model.updateMapping(
                        gesture: gesture,
                        action: $0,
                        bundleID: bundleID
                    )
                },
                onRequestShortcutRecording: {
                    shortcutRecordingGesture = gesture
                }
            )
            Button {
                model.removeMapping(gesture: gesture, bundleID: bundleID)
            } label: {
                Image(systemName: "xmark.circle")
            }
            .buttonStyle(.borderless)
            .help("删除手势")
        }
        .padding(.vertical, 9)
    }
}

struct GestureActionMenu: View {
    let action: GestureAction
    let allowDisable: Bool
    let onSelect: (GestureAction) -> Void
    let onRequestShortcutRecording: () -> Void

    var body: some View {
        Menu(action.displayName) {
            GestureActionButtons(
                allowDisable: allowDisable,
                onSelect: onSelect,
                onRequestShortcutRecording: onRequestShortcutRecording
            )
        }
        .frame(width: 180, alignment: .trailing)
    }
}

struct GestureActionButtons: View {
    let allowDisable: Bool
    let onSelect: (GestureAction) -> Void
    let onRequestShortcutRecording: () -> Void

    var body: some View {
        if allowDisable {
            Button("在此应用中禁用") { onSelect(.disabled) }
            Divider()
        }
        Button("中键点击") { onSelect(.middleClick) }
        Divider()
        Button("上一个标签页") { onSelect(.shortcut(.previousTab)) }
        Button("下一个标签页") { onSelect(.shortcut(.nextTab)) }
        ForEach(SystemAction.allCases, id: \.self) { systemAction in
            Button(systemAction.displayName) { onSelect(.system(systemAction)) }
        }
        Divider()
        Button("录制自定义快捷键…") {
            onRequestShortcutRecording()
        }
        ApplicationPickerButton(onSelect: { onSelect(.launchApp(bundleID: $0)) })
    }
}

struct ShortcutRecorderSheet: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var controller = ShortcutRecorderController()
    let onRecord: (KeyChord) -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "keyboard")
                .font(.system(size: 30))
            Text("录制自定义快捷键")
                .font(.headline)
            Text("请按下要绑定的快捷键组合。\n按 Esc 或点击取消可退出。")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            ProgressView()
                .controlSize(.small)
            Button("取消") {
                controller.cancel()
                onCancel()
                dismiss()
            }
        }
        .padding(28)
        .frame(width: 340)
        .onAppear {
            controller.start(
                onRecord: {
                    onRecord($0)
                    dismiss()
                },
                onCancel: {
                    onCancel()
                    dismiss()
                }
            )
        }
        .onDisappear {
            controller.cancel()
        }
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

extension GestureID: Identifiable {
    public var id: Self { self }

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

    fileprivate var sortOrder: Int {
        switch self {
        case .threeFingerTap: 0
        case .swipeLeft: 1
        case .swipeRight: 2
        case .swipeUp: 3
        case .swipeDown: 4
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
        case .disabled: "在此应用中禁用"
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
