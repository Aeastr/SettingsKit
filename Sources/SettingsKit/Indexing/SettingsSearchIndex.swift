import Foundation

/// A portable metadata snapshot that can be generated ahead of time and bundled.
///
/// Export one snapshot per platform, language, and feature configuration. Views,
/// bindings, footers, and actions remain in the app. See <doc:IndexingAndSearch>.
public struct SettingsSearchIndex: Codable, Sendable {
    public let nodes: [SettingsNode]

    public init(nodes: [SettingsNode]) {
        self.nodes = nodes
    }

    /// Generates metadata without presenting the settings UI.
    @MainActor
    public init(content: some SettingsContent) {
        nodes = content.makeNodes(in: SettingsContentScope(registry: SettingsNodeViewRegistry()))
    }

    /// Loads an exported index. Unsupported formats throw a decoding error.
    public init(contentsOf url: URL) throws {
        self = try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
    }

    /// Writes an index for inclusion in the app target's bundle resources.
    public func write(to url: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        try encoder.encode(self).write(to: url, options: .atomic)
    }

    /// Searches the snapshot without constructing a live settings hierarchy.
    /// Routes use the snapshot's identifiers; the app supplies live destinations.
    public func search(query: String, using search: DefaultSettingsSearch = .init()) -> [SettingsSearchResult] {
        search.search(nodes: nodes, query: query)
    }

    private enum CodingKeys: String, CodingKey { case version, nodes }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let version = try container.decode(Int.self, forKey: .version)
        guard version == 1 else {
            throw DecodingError.dataCorruptedError(forKey: .version, in: container,
                                                   debugDescription: "Unsupported settings index version: \(version)")
        }
        nodes = try container.decode([SettingsNode].self, forKey: .nodes)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(1, forKey: .version)
        try container.encode(nodes, forKey: .nodes)
    }
}
