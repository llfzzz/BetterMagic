public struct ProfileResolver: Sendable {
    public var configuration: ProfileConfiguration

    public init(configuration: ProfileConfiguration) {
        self.configuration = configuration
    }

    public func action(for gesture: GestureID, frontmostBundleID: String?) -> GestureAction {
        if let frontmostBundleID,
           let override = configuration.appOverrides[frontmostBundleID]?[gesture] {
            return override
        }
        return configuration.globalMappings[gesture] ?? .disabled
    }
}

