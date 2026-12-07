import SwiftUI

/// Renders an ordinary view and optionally registers searchable metadata.
/// Construction can occur off the main actor; rendering and registration use
/// SwiftUI's main-actor settings hierarchy.
struct ViewWrapper: SettingsContent, SettingsContentIdentityProviding {
    /// The wrapped view content stored as type-erased AnyView.
    nonisolated(unsafe) let content: AnyView

    /// The search title for this view. Nil means not indexed.
    let title: String?

    /// Additional tags for search indexing.
    let tags: [String]

    /// Indexed views already have a semantic identity. Non-indexed views retain positional identity within their semantically identified parent group.
    nonisolated(unsafe) let settingsContentIdentity: AnyHashable?

    /// Creates a non-indexed wrapper for use by `buildExpression`.
    ///
    /// This is called automatically when raw views are used in settings without `.indexed()`. The view renders normally but won't appear in search results.
    nonisolated init<Content: View>(_ content: Content) {
        self.content = AnyView(content)
        self.title = nil
        self.tags = []
        self.settingsContentIdentity = nil
    }

    /// Creates an indexed wrapper with a title only.
    nonisolated init<Content: View>(_ content: Content, title: String) {
        self.content = AnyView(content)
        self.title = title
        self.tags = []
        self.settingsContentIdentity = AnyHashable(Self.stableID(title: title, tags: []))
    }

    /// Creates an indexed wrapper with tags only.
    nonisolated init<Content: View>(_ content: Content, tags: [String]) {
        self.content = AnyView(content)
        self.title = nil
        self.tags = tags
        self.settingsContentIdentity = AnyHashable(Self.stableID(title: nil, tags: tags))
    }

    /// Creates an indexed wrapper with both title and additional tags.
    nonisolated init<Content: View>(_ content: Content, title: String, tags: [String], id: String? = nil) {
        self.content = AnyView(content)
        self.title = title
        self.tags = tags
        self.settingsContentIdentity = AnyHashable(Self.stableID(title: id ?? title, tags: tags))
    }

    @Environment(\.settingsNodeViewRegistry) private var registry
    @Environment(\.settingsIndexParentID) private var parentID

    @ViewBuilder
    var body: some View {
        if let localID = settingsContentIdentity?.base as? UUID {
            content.id(SettingsContentScope(registry: registry, parentID: parentID).scopedID(localID))
        } else {
            content
        }
    }

    /// Returns nodes for search if indexed (has title or tags).
    func makeNodes() -> [SettingsNode] {
        makeNodes(in: .shared)
    }

    func makeNodes(in scope: SettingsContentScope) -> [SettingsNode] {
        // Not indexed if no title and no tags
        guard title != nil || !tags.isEmpty else { return [] }

        let id = scope.scopedID((settingsContentIdentity?.base as? UUID) ?? Self.stableID(title: title, tags: tags))

        // Register the original content for app-owned rendering.
        scope.registry.register(id: id) { [content] in
            content
        }

        return [.item(
            id: id,
            title: title ?? tags.first ?? "",
            tags: tags,
            searchable: true
        )]
    }

    nonisolated private static func stableID(title: String?, tags: [String]) -> UUID {
        var hasher = Hasher()
        hasher.combine(title ?? tags.first)
        let hashValue = hasher.finalize()
        return UUID(uuid: uuid_t(
            UInt8((hashValue >> 56) & 0xFF), UInt8((hashValue >> 48) & 0xFF),
            UInt8((hashValue >> 40) & 0xFF), UInt8((hashValue >> 32) & 0xFF),
            UInt8((hashValue >> 24) & 0xFF), UInt8((hashValue >> 16) & 0xFF),
            UInt8((hashValue >> 8) & 0xFF),  UInt8(hashValue & 0xFF),
            0, 0, 0, 0, 0, 0, 0, 0
        ))
    }
}
