import AppKit
import BetterMaigcCore
import Foundation

@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var profile: ProfileConfiguration
    @Published private(set) var adapterStatus: MultitouchAdapterStatus = .idle
    @Published private(set) var accessibilityTrusted = false
    @Published private(set) var lastError: String?
    @Published private(set) var receivedFrameCount = 0
    @Published private(set) var lastTouchCount = 0
    @Published private(set) var maximumTouchCountSeen = 0
    @Published private(set) var recognizedGestureCount = 0
    @Published private(set) var lastRecognizedGesture: GestureID?
    @Published private(set) var executedActionCount = 0
    @Published private(set) var lastExecutedAction: GestureAction?

    let permission: AccessibilityPermission
    private let store: ProfileStore
    private let adapter: MultitouchAdapter
    private let coordinator: GestureCoordinator
    private let loginItem = LoginItemManager()
    private var permissionTimer: Timer?

    init(
        store: ProfileStore = .init(),
        permission: AccessibilityPermission = .init(),
        adapter: MultitouchAdapter = .init()
    ) {
        self.store = store
        self.permission = permission
        self.adapter = adapter

        let initialProfile: ProfileConfiguration
        var startupError: String?
        do {
            initialProfile = try store.load()
        } catch {
            initialProfile = .default
            startupError = "读取配置失败：\(error.localizedDescription)"
        }
        profile = initialProfile
        coordinator = GestureCoordinator(configuration: initialProfile)
        accessibilityTrusted = permission.isTrusted
        lastError = startupError

        adapter.onFrame = { [weak self] frame in
            DispatchQueue.main.async {
                self?.handle(frame)
            }
        }
        adapter.onStatusChange = { [weak self] status in
            DispatchQueue.main.async {
                self?.adapterStatus = status
            }
        }
        coordinator.onError = { [weak self] error in
            DispatchQueue.main.async {
                self?.lastError = error.localizedDescription
            }
        }
        coordinator.onGesture = { [weak self] gesture in
            DispatchQueue.main.async {
                self?.recognizedGestureCount += 1
                self?.lastRecognizedGesture = gesture
            }
        }
        coordinator.onActionExecuted = { [weak self] action in
            DispatchQueue.main.async {
                self?.executedActionCount += 1
                self?.lastExecutedAction = action
            }
        }

        if !profile.isPaused {
            startAdapter()
        }
        permissionTimer = .scheduledTimer(withTimeInterval: 1, repeats: true) {
            [weak self] _ in
            Task { @MainActor [weak self] in
                self?.refreshAccessibilityPermission()
            }
        }
    }

    var menuBarSymbol: String {
        if profile.isPaused { return "computermouse.fill" }
        switch adapterStatus {
        case .listening:
            return "computermouse"
        case .unsupported, .failed:
            return "exclamationmark.triangle"
        case .idle, .noMagicMouse, .paused:
            return "computermouse"
        }
    }

    var statusTitle: String {
        if profile.isPaused { return "增强功能已暂停" }
        switch adapterStatus {
        case .idle:
            return "正在启动"
        case .unsupported:
            return "当前系统不支持触点框架"
        case .noMagicMouse:
            return "未检测到已连接的 Magic Mouse"
        case let .listening(deviceCount):
            return "已连接 \(deviceCount) 只 Magic Mouse"
        case .paused:
            return "增强功能已暂停"
        case let .failed(message):
            return "运行异常：\(message)"
        }
    }

    var loginAtLaunchEnabled: Bool {
        loginItem.isEnabled
    }

    func requestAccessibility() {
        permission.prompt()
        accessibilityTrusted = permission.isTrusted
    }

    func openAccessibilitySettings() {
        guard let url = URL(
            string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        ) else {
            return
        }
        NSWorkspace.shared.open(url)
    }

    func setPaused(_ isPaused: Bool) {
        updateProfile { $0.isPaused = isPaused }
        if isPaused {
            adapter.pause()
        } else {
            startAdapter()
        }
    }

    func restartAdapter() {
        guard !profile.isPaused else { return }
        startAdapter()
    }

    func updateMapping(
        gesture: GestureID,
        action: GestureAction,
        bundleID: String? = nil
    ) {
        updateProfile {
            if let bundleID {
                var mappings = $0.appOverrides[bundleID] ?? [:]
                mappings[gesture] = action
                $0.appOverrides[bundleID] = mappings
            } else {
                $0.globalMappings[gesture] = action
            }
        }
    }

    func addOverride(bundleID: String) {
        let normalized = bundleID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { return }
        updateProfile {
            $0.appOverrides[normalized] = $0.appOverrides[normalized] ?? [:]
        }
    }

    func removeOverride(bundleID: String) {
        updateProfile { $0.appOverrides[bundleID] = nil }
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            try loginItem.setEnabled(enabled)
            updateProfile { $0.launchAtLogin = enabled }
        } catch {
            lastError = "修改登录启动失败：\(error.localizedDescription)"
        }
    }

    func completeOnboarding() {
        updateProfile { $0.didCompleteOnboarding = true }
    }

    func clearLastError() {
        lastError = nil
    }

    func resetDiagnostics() {
        receivedFrameCount = 0
        lastTouchCount = 0
        maximumTouchCountSeen = 0
        recognizedGestureCount = 0
        lastRecognizedGesture = nil
        executedActionCount = 0
        lastExecutedAction = nil
        lastError = nil
    }

    func openReleasesPage() {
        NSWorkspace.shared.open(ProductLinks.releases)
    }

    private func startAdapter() {
        do {
            try adapter.start()
            adapterStatus = adapter.status
        } catch {
            adapterStatus = adapter.status
            lastError = "启动触点监听失败：\(error.localizedDescription)"
        }
    }

    private func handle(_ frame: TouchFrame) {
        receivedFrameCount += 1
        lastTouchCount = frame.touches.count
        maximumTouchCountSeen = max(maximumTouchCountSeen, frame.touches.count)
        coordinator.handle(frame)
    }

    private func refreshAccessibilityPermission() {
        accessibilityTrusted = permission.isTrusted
    }

    private func updateProfile(_ change: (inout ProfileConfiguration) -> Void) {
        var updated = profile
        change(&updated)
        profile = updated
        coordinator.update(configuration: updated)
        do {
            try store.save(updated)
        } catch {
            lastError = "保存配置失败：\(error.localizedDescription)"
        }
    }
}

enum ProductLinks {
    static let releases = URL(string: "https://github.com/BetterMaigc/BetterMaigc/releases")!
}
