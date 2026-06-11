import AppKit
import BetterMagicCore
import Foundation

@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var profile: ProfileConfiguration
    @Published private(set) var accessibilityTrusted = false
    @Published private(set) var lastError: String?

    let permission: AccessibilityPermission
    private let store: ProfileStore
    private let adapter: MultitouchAdapter
    private let coordinator: GestureCoordinator
    private let loginItem = LoginItemManager()
    private let updateChecker: UpdateChecking
    private var permissionTimer: Timer?

    init(
        store: ProfileStore = .init(),
        permission: AccessibilityPermission = .init(),
        adapter: MultitouchAdapter = .init(),
        updateChecker: UpdateChecking? = nil,
        startsServices: Bool = true
    ) {
        self.store = store
        self.permission = permission
        self.adapter = adapter
        self.updateChecker = updateChecker ?? SparkleUpdateChecker()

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
        coordinator.onError = { [weak self] error in
            DispatchQueue.main.async {
                self?.handle(error)
            }
        }

        if startsServices {
            startAdapter()
            permissionTimer = .scheduledTimer(withTimeInterval: 1, repeats: true) {
                [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.refreshAccessibilityPermission()
                }
            }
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

    func removeMapping(gesture: GestureID, bundleID: String? = nil) {
        updateProfile {
            if let bundleID {
                var mappings = $0.appOverrides[bundleID] ?? [:]
                mappings[gesture] = nil
                $0.appOverrides[bundleID] = mappings
            } else {
                $0.globalMappings[gesture] = nil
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

    func checkForUpdates() {
        updateChecker.checkForUpdates()
    }

    private func startAdapter() {
        do {
            try adapter.start()
        } catch {
            lastError = "启动触点监听失败：\(error.localizedDescription)"
        }
    }

    private func handle(_ frame: TouchFrame) {
        coordinator.handle(frame)
    }

    private func handle(_ error: Error) {
        if error as? ActionExecutorError == .accessibilityPermissionRequired {
            presentAccessibilityPermissionAlert(message: error.localizedDescription)
        } else {
            lastError = error.localizedDescription
        }
    }

    private func presentAccessibilityPermissionAlert(message: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "需要辅助功能权限"
        alert.informativeText = message
        alert.alertStyle = .warning
        alert.addButton(withTitle: "打开辅助功能设置")
        alert.addButton(withTitle: "取消")
        if alert.runModal() == .alertFirstButtonReturn {
            openAccessibilitySettings()
        }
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
    static let releases = URL(string: "https://github.com/llfzzz/BetterMagic/releases")!
}
