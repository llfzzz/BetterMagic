import ApplicationServices

public protocol AccessibilityAuthorizing: AnyObject {
    var isTrusted: Bool { get }
    func prompt()
}

public final class AccessibilityPermission: AccessibilityAuthorizing {
    public init() {}

    public var isTrusted: Bool {
        AXIsProcessTrustedWithOptions([
            kAXTrustedCheckOptionPrompt.takeUnretainedValue(): false,
        ] as CFDictionary)
    }

    public func prompt() {
        AXIsProcessTrustedWithOptions([
            kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true,
        ] as CFDictionary)
    }
}

