import Foundation
import Testing
@testable import BetterMaigcCore

struct ProfileTests {
    @Test func defaultProfileContainsStableFiveGestureMappings() {
        let profile = ProfileConfiguration.default

        #expect(profile.globalMappings[.threeFingerTap] == .middleClick)
        #expect(profile.globalMappings[.swipeLeft] == .shortcut(.previousTab))
        #expect(profile.globalMappings[.swipeRight] == .shortcut(.nextTab))
        #expect(profile.globalMappings[.swipeUp] == .system(.missionControl))
        #expect(profile.globalMappings[.swipeDown] == .system(.showDesktop))
    }

    @Test func appOverrideWinsOverGlobalMapping() {
        var profile = ProfileConfiguration.default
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
        profile.isPaused = true

        try store.save(profile)

        #expect(try store.load() == profile)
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

