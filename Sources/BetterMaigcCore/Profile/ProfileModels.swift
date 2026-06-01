import Foundation

public enum KeyModifier: String, CaseIterable, Codable, Hashable, Sendable {
    case command
    case control
    case option
    case shift
}

public struct KeyChord: Codable, Hashable, Sendable {
    public let keyCode: UInt16
    public let modifiers: Set<KeyModifier>

    public init(keyCode: UInt16, modifiers: Set<KeyModifier> = []) {
        self.keyCode = keyCode
        self.modifiers = modifiers
    }

    public static let previousTab = KeyChord(keyCode: 48, modifiers: [.control, .shift])
    public static let nextTab = KeyChord(keyCode: 48, modifiers: [.control])
}

public enum SystemAction: String, CaseIterable, Codable, Hashable, Sendable {
    case missionControl
    case showDesktop
    case applicationSwitcher
    case minimizeWindow
    case closeWindow
    case playPause
    case volumeUp
    case volumeDown
}

public enum GestureAction: Codable, Hashable, Sendable {
    case disabled
    case middleClick
    case system(SystemAction)
    case shortcut(KeyChord)
    case launchApp(bundleID: String)
}

public struct ProfileConfiguration: Codable, Equatable, Sendable {
    public var version: Int
    public var isPaused: Bool
    public var launchAtLogin: Bool
    public var didCompleteOnboarding: Bool
    public var globalMappings: [GestureID: GestureAction]
    public var appOverrides: [String: [GestureID: GestureAction]]

    public init(
        version: Int = 1,
        isPaused: Bool = false,
        launchAtLogin: Bool = false,
        didCompleteOnboarding: Bool = false,
        globalMappings: [GestureID: GestureAction],
        appOverrides: [String: [GestureID: GestureAction]] = [:]
    ) {
        self.version = version
        self.isPaused = isPaused
        self.launchAtLogin = launchAtLogin
        self.didCompleteOnboarding = didCompleteOnboarding
        self.globalMappings = globalMappings
        self.appOverrides = appOverrides
    }

    public static let `default` = ProfileConfiguration(
        globalMappings: [
            .threeFingerTap: .middleClick,
            .swipeLeft: .shortcut(.previousTab),
            .swipeRight: .shortcut(.nextTab),
            .swipeUp: .system(.missionControl),
            .swipeDown: .system(.showDesktop),
        ]
    )
}

