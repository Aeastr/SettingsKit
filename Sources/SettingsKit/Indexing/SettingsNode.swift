import Foundation

/// The presentation mode for a settings group.
public enum SettingsGroupPresentation: String, Codable, Sendable, Hashable {
    /// Display the group as a navigation link that opens its content.
    case navigation

    /// Display the group inline as a section.
    case inline
}


/// Semantic metadata for a group or indexed item in a settings hierarchy.
///
/// Nodes contain no SwiftUI views or presentation decoration. A ``SettingsContentScope`` associates identifiers with live content while a host builds the hierarchy.
public enum SettingsNode: Codable, Identifiable, Hashable, @unchecked Sendable {
    /// A group in the settings hierarchy.
    case group(
        id: UUID,
        title: String,
        systemImage: String? = nil,
        tags: [String],
        presentation: SettingsGroupPresentation,
        children: [SettingsNode],
        searchable: Bool = true,
        search: SettingsSearchMetadata = .init()
    )

    /// An individually indexed settings control.
    case item(
        id: UUID,
        title: String,
        tags: [String],
        searchable: Bool,
        search: SettingsSearchMetadata = .init()
    )

    /// The identity used for lookup, navigation, and SwiftUI diffing.
    public var id: UUID {
        switch self {
        case .group(let id, _, _, _, _, _, _, _), .item(let id, _, _, _, _): id
        }
    }

    /// The semantic title used by navigation and search.
    public var title: String {
        switch self {
        case .group(_, let title, _, _, _, _, _, _), .item(_, let title, _, _, _): title
        }
    }

    /// The search symbol, falling back to a page or section's declared symbol.
    public var systemImage: String? {
        if let image = searchMetadata.systemImage { return image }
        guard case .group(_, _, let systemImage, _, _, _, _, _) = self else { return nil }
        return systemImage
    }

    /// Additional search keywords.
    public var tags: [String] {
        switch self {
        case .group(_, _, _, let tags, _, _, _, _), .item(_, _, let tags, _, _): tags
        }
    }

    /// The group's presentation mode, or `nil` for an item.
    public var presentation: SettingsGroupPresentation? {
        guard case .group(_, _, _, _, let presentation, _, _, _) = self else { return nil }
        return presentation
    }

    /// The subject represented by this node, independent of result presentation.
    public var kind: SettingsEntryKind {
        if isGroup { return presentation == .navigation ? .page : .section }
        return searchMetadata.kind == .action ? .action : .setting
    }

    public var searchMetadata: SettingsSearchMetadata {
        switch self {
        case .group(_, _, _, _, _, _, _, let search), .item(_, _, _, _, let search): search
        }
    }

    public var searchTitle: String { searchMetadata.title ?? title }

    /// Whether this entry can independently match. Pages, sections, and indexed
    /// items are eligible by default. Opting out keeps descendants searchable.
    public var isSearchable: Bool {
        isIncludedInSearch && (searchMetadata.isResult ?? true)
    }

    /// Whether search may inspect this node and its descendants. An entry can
    /// suppress its own result while still contributing ancestry and children.
    /// Custom search implementations should skip excluded nodes and their children.
    public var isIncludedInSearch: Bool {
        switch self {
        case .group(_, _, _, _, _, _, let searchable, _), .item(_, _, _, let searchable, _): searchable
        }
    }

    /// Nested nodes for a group, or `nil` for an item.
    public var children: [SettingsNode]? {
        guard case .group(_, _, _, _, _, let children, _, _) = self else { return nil }
        return children
    }

    /// Whether this node represents a group.
    public var isGroup: Bool {
        if case .group = self { return true }
        return false
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    public static func == (lhs: SettingsNode, rhs: SettingsNode) -> Bool {
        lhs.id == rhs.id
    }

}
