#if os(macOS) || os(iOS)
import SwiftUI

/// Session history keeps identities only; labels and routes use the current index.
struct SettingsRecentPages {
    private(set) var pageIDs: [UUID] = []
    private let limit = 8

    mutating func record(_ id: UUID) {
        guard pageIDs.first != id else { return }
        pageIDs.removeAll { $0 == id }
        pageIDs.insert(id, at: 0)
        pageIDs = Array(pageIDs.prefix(limit))
    }

    func results(in nodes: [SettingsNode]) -> [SettingsSearchResult] {
        var pages: [UUID: SettingsSearchResult] = [:]
        func visit(_ nodes: [SettingsNode], ancestors: [SettingsNode]) {
            for node in nodes where node.isIncludedInSearch {
                if node.kind == .page, node.isSearchable, pageIDs.contains(node.id) {
                    let match = SettingsSearchMatch(entry: node, ancestors: ancestors, score: 0, orderIndex: 0)
                    pages[node.id] = SettingsSearchResult(
                        entry: node, breadcrumbs: ancestors, destination: match.destination(), matches: []
                    )
                }
                visit(node.children ?? [], ancestors: ancestors + [node])
            }
        }
        visit(nodes, ancestors: [])
        return pageIDs.compactMap { pages[$0] }
    }
}

private struct SettingsPageVisitKey: EnvironmentKey {
    static let defaultValue: (@MainActor (UUID) -> Void)? = nil
}

extension EnvironmentValues {
    var settingsPageVisit: (@MainActor (UUID) -> Void)? {
        get { self[SettingsPageVisitKey.self] }
        set { self[SettingsPageVisitKey.self] = newValue }
    }
}
#endif
