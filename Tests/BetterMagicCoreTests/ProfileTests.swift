import Foundation
import Testing
@testable import BetterMagicCore

struct ProfileTests {
    @Test func defaultProfileStartsWithNoGestureMappings() {
        let profile = ProfileConfiguration.default

        #expect(profile.version == 2)
        #expect(profile.globalMappings.isEmpty)
        #expect(profile.appOverrides.isEmpty)
    }

    @Test func appOverrideWinsOverGlobalMapping() {
        var profile = ProfileConfiguration.default
        profile.globalMappings[.swipeDown] = .system(.showDesktop)
        profile.appOverrides["com.apple.Safari"] = [.swipeDown: .disabled]
        let resolver = ProfileResolver(configuration: profile)

        #expect(resolver.action(for: .swipeDown, frontmostBundleID: "com.apple.Safari") == .disabled)
        #expect(resolver.action(for: .swipeDown, frontmostBundleID: "com.apple.finder") == .system(.showDesktop))
    }

    @Test func storePersistsProfile() throws {
        let directory = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        let store = ProfileStore(directoryURL: directory)
        var profile = ProfileConfiguration.default
        profile.launchAtLogin = true

        try store.save(profile)

        #expect(try store.load() == profile)
    }

    @Test func storeBacksUpAndClearsVersionOneMappingsDuringMigration() throws {
        let directory = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let legacy = LegacyProfileConfiguration(
            version: 1,
            isPaused: true,
            launchAtLogin: true,
            didCompleteOnboarding: true,
            globalMappings: [.threeFingerTap: .middleClick],
            appOverrides: ["com.apple.Safari": [.swipeDown: .disabled]]
        )
        try JSONEncoder().encode(legacy).write(to: directory.appending(path: "config.json"))
        let store = ProfileStore(directoryURL: directory)

        let migrated = try store.load()

        #expect(migrated.version == 2)
        #expect(migrated.launchAtLogin)
        #expect(migrated.didCompleteOnboarding)
        #expect(migrated.globalMappings.isEmpty)
        #expect(migrated.appOverrides.isEmpty)
        #expect(
            try FileManager.default.contentsOfDirectory(atPath: directory.path)
                .contains(where: { $0.hasPrefix("config.v1-") && $0.hasSuffix(".json") })
        )
        #expect(try store.load() == migrated)
    }

    @Test func storeBacksUpCorruptProfileAndRestoresDefaults() throws {
        let directory = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("not-json".utf8).write(to: directory.appending(path: "config.json"))
        let store = ProfileStore(directoryURL: directory)

        #expect(try store.load() == .default)
        #expect(
            try FileManager.default.contentsOfDirectory(atPath: directory.path)
                .contains(where: { $0.hasPrefix("config.corrupt-") && $0.hasSuffix(".json") })
        )
    }
}

private struct LegacyProfileConfiguration: Codable {
    let version: Int
    let isPaused: Bool
    let launchAtLogin: Bool
    let didCompleteOnboarding: Bool
    let globalMappings: [GestureID: GestureAction]
    let appOverrides: [String: [GestureID: GestureAction]]
}
