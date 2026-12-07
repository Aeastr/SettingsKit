import Foundation

/// Resolves a route of uniquely named pages. The host selects the first page
/// and places the remaining pages in its nested navigation path.
public struct SettingsNavigationRequest: Identifiable, Hashable {
    public let id = UUID()
    /// Page titles in route order; inline sections are traversed automatically.
    public let groupTitles: [String]

    public init(groupTitles: [String]) {
        self.groupTitles = groupTitles
    }

    func resolve(in nodes: [SettingsNode]) -> [SettingsNode]? {
        guard !groupTitles.isEmpty else { return nil }
        var candidates = nodes
        var destinations: [SettingsNode] = []
        for title in groupTitles {
            let matches = navigationGroups(named: title, in: candidates)
            guard matches.count == 1 else { return nil }
            destinations.append(matches[0])
            candidates = matches[0].children ?? []
        }
        return destinations
    }

    private func navigationGroups(named title: String, in nodes: [SettingsNode]) -> [SettingsNode] {
        nodes.flatMap { node -> [SettingsNode] in
            guard case .group(_, let nodeTitle, _, _, let presentation, let children, _, _) = node else { return [] }
            if presentation == .inline { return navigationGroups(named: title, in: children) }
            return nodeTitle == title ? [node] : []
        }
    }
}

/// A reveal command survives destination mounting until the app acknowledges it.
/// A fresh identity allows selecting the same search result repeatedly.
public struct SettingsRevealRequest: Identifiable, Sendable, Equatable {
    public let id: UUID
    public let pageID: UUID?
    public let targetID: UUID

    public init(pageID: UUID?, targetID: UUID) {
        id = UUID()
        self.pageID = pageID
        self.targetID = targetID
    }
}

public enum SettingsNavigationStyle: Sendable {
    case stack, split
}

extension SettingsDestination {
    /// Validates the complete route and reveal location against the current
    /// hierarchy. Hidden-from-search pages remain normally navigable.
    func resolve(in nodes: [SettingsNode]) -> [SettingsNode]? {
        func visibleEntries(_ nodes: [SettingsNode]) -> [SettingsNode] {
            nodes.flatMap { node in
                [node] + (node.kind == .section ? visibleEntries(node.children ?? []) : [])
            }
        }
        var children = nodes
        var pages: [SettingsNode] = []
        for id in pageIDs {
            let candidates = visibleEntries(children).filter { $0.kind == .page && $0.id == id }
            guard candidates.count == 1, let page = candidates.first else { return nil }
            pages.append(page)
            children = page.children ?? []
        }
        if let revealID, !visibleEntries(children).contains(where: { $0.id == revealID }) { return nil }
        return pages
    }
}
