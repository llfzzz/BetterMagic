public struct MultitouchDeviceDescriptor: Equatable, Sendable {
    public let deviceID: UInt64
    public let familyID: Int32

    public init(deviceID: UInt64, familyID: Int32) {
        self.deviceID = deviceID
        self.familyID = familyID
    }
}

public struct MagicMouseDeviceSelector: Sendable {
    public static let magicMouseFamilyID: Int32 = 112

    public init() {}

    public func select(
        from devices: [MultitouchDeviceDescriptor],
        registryMagicMouseIDs: Set<UInt64>
    ) -> [MultitouchDeviceDescriptor] {
        devices.filter {
            $0.familyID == Self.magicMouseFamilyID
                && registryMagicMouseIDs.contains($0.deviceID)
        }
    }
}

