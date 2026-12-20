import Foundation

struct VinylPlayback: Codable {
    let title: String
    let artist: String
    let isPlaying: Bool
    let updatedAt: Date
    var cover: Data?
}

enum VinylWidgetStore {
    static let kind = "BeatBossVinylWidget"
    static let group = "group.com.beatboss.vinyllab"

    static func snapshotURL() -> URL? {
        // AltStore's re-signing process can append the team's identifier and
        // writes the actual provisioned IDs into each bundle's Info.plist.
        let signed = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] ?? []
        for id in signed.filter({ $0 == group || $0.hasPrefix(group + ".") }) + [group] {
            if let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: id) {
                return container.appendingPathComponent("vinyl-playback.json")
            }
        }
        return nil
    }

    static func load() -> VinylPlayback? {
        guard let url = snapshotURL(), let bytes = try? Data(contentsOf: url),
              bytes.count <= 256_000 else { return nil }
        return try? JSONDecoder().decode(VinylPlayback.self, from: bytes)
    }

    static func save(_ value: VinylPlayback?, at url: URL) throws {
        if let value = value {
            let bytes = try JSONEncoder().encode(value)
            try bytes.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } else if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
    }
}
