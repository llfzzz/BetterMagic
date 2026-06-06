import Testing
@testable import BetterMagicCore

struct MultitouchDeviceSelectorTests {
    @Test func selectsOnlyRegistryConfirmedMagicMouse() {
        let selector = MagicMouseDeviceSelector()
        let devices = [
            MultitouchDeviceDescriptor(deviceID: 11, familyID: 112),
            MultitouchDeviceDescriptor(deviceID: 12, familyID: 110),
            MultitouchDeviceDescriptor(deviceID: 13, familyID: 112),
        ]

        #expect(
            selector.select(from: devices, registryMagicMouseIDs: [11]) == [
                MultitouchDeviceDescriptor(deviceID: 11, familyID: 112),
            ]
        )
    }

    @Test func doesNotGuessWhenRegistryHasNoMagicMouse() {
        let selector = MagicMouseDeviceSelector()

        #expect(
            selector.select(
                from: [MultitouchDeviceDescriptor(deviceID: 11, familyID: 112)],
                registryMagicMouseIDs: []
            ).isEmpty
        )
    }

    @Test func runtimeReportsMissingPrivateFramework() {
        #expect(throws: MultitouchRuntimeError.frameworkUnavailable) {
            try MultitouchRuntime(path: "/definitely/missing/MultitouchSupport.framework")
        }
    }
}

