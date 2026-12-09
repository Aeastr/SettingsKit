import Foundation

/// The meaning of an indexed entry, independent of its visual layout.
public enum SettingsEntryKind: String, Codable, Sendable, Hashable {
    case page, section, setting, action
}

/// App-authored discovery information. Terms can include synonyms, task phrases,
/// and picker choices without turning those choices into separate results.
public struct SettingsSearchMetadata: Codable, Sendable, Hashable {
    public var title: String?
    public var systemImage: String?
    public var terms: [String]
    public var isResult: Bool?
    public var kind: SettingsEntryKind?
    public var selection: SettingsSearchSelection?

    public init(title: String? = nil, systemImage: String? = nil, terms: [String] = [], isResult: Bool? = nil,
                kind: SettingsEntryKind? = nil, selection: SettingsSearchSelection? = nil) {
        self.title = title
        self.systemImage = systemImage
        self.terms = terms
        self.isResult = isResult
        self.kind = kind
        self.selection = selection
    }
}

/// Which subjects may match. Descendants are still visited in pages-only mode.
public enum SettingsSearchScope: Sendable, Hashable {
    case pages, all
}

/// Whether to return individual subjects or one result per containing page.
public enum SettingsSearchResultMode: Sendable, Hashable {
    case matches, pages
}

/// Where selecting a result leads. Apps can also choose a destination per row
/// using `SettingsSearchMatch.destination(for:)`.
public enum SettingsSearchSelection: String, Codable, Sendable, Hashable {
    /// Open a page's destination; reveal other entries in their containing page.
    case destination
    /// Open the page containing the entry, without scrolling to it.
    case containingPage
    /// Open the containing page and reveal the entry, including navigation rows.
    case reveal
}

/// A complete page route and optional location within its final page.
/// An empty route addresses the settings root. IDs belong to the current index.
public struct SettingsDestination: Sendable, Hashable {
    public let pageIDs: [UUID]
    public let revealID: UUID?

    public init(pageIDs: [UUID], revealID: UUID? = nil) {
        self.pageIDs = pageIDs
        self.revealID = revealID
    }
}

/// One matched subject, retaining its context even when results show only pages.
public struct SettingsSearchMatch: Identifiable, Sendable {
    public var id: UUID { entry.id }
    public let entry: SettingsNode
    public let ancestors: [SettingsNode]
    public let score: Int
    public let orderIndex: Int

    public init(entry: SettingsNode, ancestors: [SettingsNode], score: Int, orderIndex: Int) {
        self.entry = entry
        self.ancestors = ancestors
        self.score = score
        self.orderIndex = orderIndex
    }

    public var containingPage: SettingsNode? { ancestors.last { $0.kind == .page } }

    public func destination(for selection: SettingsSearchSelection = .destination) -> SettingsDestination {
        let pages = ancestors.filter { $0.kind == .page }.map(\.id)
        switch selection {
        case .destination:
            return entry.kind == .page
                ? SettingsDestination(pageIDs: pages + [entry.id])
                : SettingsDestination(pageIDs: pages, revealID: entry.id)
        case .containingPage:
            return SettingsDestination(pageIDs: pages)
        case .reveal:
            return SettingsDestination(pageIDs: pages, revealID: entry.id)
        }
    }
}

/// A presentation-neutral navigation result. It contains no live controls.
public struct SettingsSearchResult: Identifiable, Sendable {
    public var id: UUID { entry.id }
    public let entry: SettingsNode
    /// Structured ancestors; apps decide which labels to display as breadcrumbs.
    public let breadcrumbs: [SettingsNode]
    public let destination: SettingsDestination
    /// Actual matched subjects, sorted by relevance then declaration order.
    public let matches: [SettingsSearchMatch]

    public init(entry: SettingsNode, breadcrumbs: [SettingsNode],
                destination: SettingsDestination, matches: [SettingsSearchMatch]) {
        self.entry = entry
        self.breadcrumbs = breadcrumbs
        self.destination = destination
        self.matches = matches
    }
}
