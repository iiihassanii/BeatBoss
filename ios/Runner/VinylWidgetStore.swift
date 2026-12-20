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

    private static let entitlement = "com.apple.security.application-groups"
    private static let profileGroups = provisionedGroups(Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision")
        .flatMap { try? Data(contentsOf: $0, options: .mappedIfSafe) })
    private static let candidates = candidateGroups(
        profile: profileGroups,
        altStore: Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] ?? [])

    /// A profile can help discover a group name rewritten by the installer.
    /// It never grants access: the OS checks the running binary's signing
    /// entitlement in containerURL(forSecurityApplicationGroupIdentifier:).
    static func provisionedGroups(_ data: Data?) -> [String]? {
        guard let data, data.count <= 2_000_000,
              let start = data.range(of: Data("<plist".utf8)),
              let end = data.range(of: Data("</plist>".utf8), in: start.upperBound..<data.endIndex),
              let object = try? PropertyListSerialization.propertyList(
                from: data.subdata(in: start.lowerBound..<end.upperBound), options: [], format: nil),
              let plist = object as? [String: Any],
              let entitlements = plist["Entitlements"] as? [String: Any] else { return nil }
        return entitlements[entitlement] as? [String] ?? []
    }

    static func candidateGroups(profile: [String]?, altStore: [String]) -> [String] {
        // Never pick unrelated containers or the installed main app's state.
        // The extension and runner resolve their own profile independently.
        var seen = Set<String>()
        let all = (profile ?? []) + altStore + [group]
        return all.filter { id in
            (id == group || id.hasPrefix(group + ".")) && seen.insert(id).inserted
        }
    }

    static func snapshotURL() -> URL? {
        for id in candidates {
            if let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: id) {
                return container.appendingPathComponent("vinyl-playback.json")
            }
        }
        return nil
    }

    static var unavailableMessage: String {
        if let profileGroups, !profileGroups.contains(where: { $0 == group || $0.hasPrefix(group + ".") }) {
            return "No BeatBoss App Group"
        }
        return "App Group unavailable"
    }

    static func load() -> VinylPlayback? {
        guard let url = snapshotURL(), let bytes = try? Data(contentsOf: url),
              bytes.count <= 256_000 else { return nil }
        return try? JSONDecoder().decode(VinylPlayback.self, from: bytes)
    }

    static func save(_ value: VinylPlayback?, at url: URL) throws {
        if let value = value {
            let bytes = try JSONEncoder().encode(value)
            #if os(iOS)
            try bytes.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            #else
            try bytes.write(to: url, options: .atomic)
            #endif
        } else if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
    }
}
