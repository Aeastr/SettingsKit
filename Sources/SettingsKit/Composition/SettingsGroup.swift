import SwiftUI

/// A titled group that contains settings controls or nested groups.
///
/// `SettingsGroup` describes semantic hierarchy only. It renders ordinary navigation links and sections. Build custom presentation with app-owned SwiftUI views.
public struct SettingsGroup<Content: SettingsContent>: SettingsContent, SettingsContentIdentityProviding {
    var id: UUID
    let title: String
    let systemImage: String?
    let footer: String?
    var tags: [String]
    let presentation: SettingsGroupPresentation
    private let makeContent: () -> Content
    var content: Content { makeContent() }

    var settingsContentIdentity: AnyHashable? { id }

    /// Creates a semantic settings group.
    ///
    /// - Parameters:
    ///   - title: The title used by navigation and search.
    ///   - presentation: Whether the group navigates or renders inline.
    ///   - systemImage: An optional SF Symbol used by the group label.
    ///   - footer: Optional explanatory text for the group.
    ///   - content: A retained builder evaluated independently for indexing and rendering.
    public init(
        _ title: String,
        _ presentation: SettingsGroupPresentation = .navigation,
        systemImage: String? = nil,
        footer: String? = nil,
        @SettingsContentBuilder content: @escaping () -> Content
    ) {
        var hasher = Hasher()
        hasher.combine(title)
        hasher.combine(presentation)
        hasher.combine(systemImage)
        let hashValue = hasher.finalize()
        self.id = UUID(uuid: uuid_t(
            UInt8((hashValue >> 56) & 0xFF), UInt8((hashValue >> 48) & 0xFF),
            UInt8((hashValue >> 40) & 0xFF), UInt8((hashValue >> 32) & 0xFF),
            UInt8((hashValue >> 24) & 0xFF), UInt8((hashValue >> 16) & 0xFF),
            UInt8((hashValue >> 8) & 0xFF), UInt8(hashValue & 0xFF),
            0, 0, 0, 0, 0, 0, 0, 0
        ))

        self.title = title
        self.systemImage = systemImage
        self.footer = footer
        self.tags = []
        self.presentation = presentation
        self.makeContent = content
    }

    @Environment(\.settingsNodeViewRegistry) private var registry
    @Environment(\.settingsIndexParentID) private var parentID

    /// A navigation link or inline section containing the live settings views.
    public var body: some View {
        let id = SettingsContentScope(registry: registry, parentID: parentID).scopedID(self.id)
        switch presentation {
        case .navigation:
            NavigationLink(value: SettingsGroupConfiguration(
                id: id,
                title: title,
                systemImage: systemImage,
                footer: footer,
                presentation: presentation,
                content: AnyView(RegisteredSettingsNodeContent(id: id, registry: registry)),
                children: registry.children(for: id) ?? []
            )) {
                if let systemImage { Label(title, systemImage: systemImage) }
                else { Text(title) }
            }
            .id(id)
        case .inline:
            Section {
                content.environment(\.settingsIndexParentID, id)
            } header: {
                if !title.isEmpty {
                    if let systemImage { Label(title, systemImage: systemImage) }
                    else { Text(title) }
                }
            } footer: {
                if let footer { Text(footer) }
            }
            .id(id)
        }
    }

    /// Builds metadata using the shared compatibility scope.
    public func makeNodes() -> [SettingsNode] {
        makeNodes(in: .shared)
    }

    /// Builds semantic metadata and registers the group's live destination.
    public func makeNodes(in scope: SettingsContentScope) -> [SettingsNode] {
        let id = scope.scopedID(self.id)
        let children = content.makeNodes(in: SettingsContentScope(
            registry: scope.registry, parentID: id, isIncludedInSearch: scope.isIncludedInSearch
        ))
        return makeNode(children: children, in: scope)
    }

    func makeNode(children: [SettingsNode], in scope: SettingsContentScope) -> [SettingsNode] {
        let id = scope.scopedID(self.id)
        scope.registry.registerChildren(children, for: id)
        scope.registry.registerFooter(footer, for: id)
        scope.registry.register(id: id) { [makeContent] in
            AnyView(makeContent().environment(\.settingsIndexParentID, id))
        }
        return [.group(
            id: id, title: title, systemImage: systemImage, tags: tags,
            presentation: presentation, children: children,
            searchable: scope.isIncludedInSearch
        )]
    }

}

public extension SettingsGroup {
    /// Distinguishes siblings with the same title using a stable model identity.
    func settingsID(_ value: String) -> Self {
        var copy = self
        copy.id = SettingsContentScope.identity(value)
        return copy
    }

    /// Adds alternate search terms to the group.
    func settingsTags(_ tags: [String]) -> Self {
        var copy = self
        copy.tags = tags
        return copy
    }
}

public extension SettingsGroup {
    /// Live children with the same identity scope as the indexed hierarchy.
    /// App-owned section/card renderers can use this instead of rendering their
    /// raw children, so reveal anchors and repeated names keep their scope.
    var scopedContent: some View {
        ScopedSettingsGroupContent(group: self)
    }
}

private struct ScopedSettingsGroupContent<Content: SettingsContent>: View {
    let group: SettingsGroup<Content>
    @Environment(\.settingsNodeViewRegistry) private var registry
    @Environment(\.settingsIndexParentID) private var parentID

    var body: some View {
        let id = SettingsContentScope(registry: registry, parentID: parentID).scopedID(group.id)
        group.content.environment(\.settingsIndexParentID, id).id(id)
    }
}

extension SettingsGroup: SettingsIndexPartitioning {
    func makeIndexPlan(in scope: SettingsContentScope) -> SettingsIndexPlan {
        let parentID = scope.scopedID(id)
        let included = scope.isIncludedInSearch
        return SettingsIndexPlan(children: [{ registry in
            settingsIndexPlan(for: content, in: SettingsContentScope(
                registry: registry, parentID: parentID, isIncludedInSearch: included
            ))
        }]) { children, registry in
            makeNode(children: children.flatMap { $0 }, in: SettingsContentScope(
                registry: registry, parentID: scope.parentID, isIncludedInSearch: included
            ))
        }
    }
}
