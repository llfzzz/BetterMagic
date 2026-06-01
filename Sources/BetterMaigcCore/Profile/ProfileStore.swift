import Foundation

public struct ProfileStore: Sendable {
    public let directoryURL: URL

    public init(directoryURL: URL = Self.defaultDirectoryURL) {
        self.directoryURL = directoryURL
    }

    public func load() throws -> ProfileConfiguration {
        let fileURL = configURL
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return .default
        }

        do {
            return try JSONDecoder().decode(
                ProfileConfiguration.self,
                from: Data(contentsOf: fileURL)
            )
        } catch {
            let backupURL = directoryURL.appending(
                path: "config.corrupt-\(Self.timestamp()).json"
            )
            try FileManager.default.moveItem(at: fileURL, to: backupURL)
            return .default
        }
    }

    public func save(_ configuration: ProfileConfiguration) throws {
        try FileManager.default.createDirectory(
            at: directoryURL,
            withIntermediateDirectories: true
        )
        let data = try JSONEncoder.prettyPrinted.encode(configuration)
        try data.write(to: configURL, options: .atomic)
    }

    private var configURL: URL {
        directoryURL.appending(path: "config.json")
    }

    public static var defaultDirectoryURL: URL {
        FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        )[0].appending(path: "BetterMaigc", directoryHint: .isDirectory)
    }

    private static func timestamp() -> String {
        ISO8601DateFormatter().string(from: Date())
            .replacingOccurrences(of: ":", with: "-")
    }
}

private extension JSONEncoder {
    static var prettyPrinted: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}
