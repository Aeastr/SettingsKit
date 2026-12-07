import SwiftUI

public extension SettingsContent {
    /// Describes this subject for search without changing its visible label.
    /// Pages, sections, and indexed items match by default. `isResult: false`
    /// hides only this subject, keeping its ancestry and descendants available.
    /// Use `.action` for indexed action UI.
    func settingsSearchEntry(title: String? = nil, systemImage: String? = nil, terms: [String] = [],
                             isResult: Bool? = nil, kind: SettingsEntryKind? = nil,
                             selection: SettingsSearchSelection? = nil) -> some SettingsContent {
        SearchEntryContent(content: self, metadata: SettingsSearchMetadata(
            title: title, systemImage: systemImage, terms: terms, isResult: isResult, kind: kind, selection: selection))
    }
}

private struct SearchEntryContent<Content: SettingsContent>: SettingsContent, SettingsContentIdentityProviding {
    let content: Content
    let metadata: SettingsSearchMetadata
    var settingsContentIdentity: AnyHashable? {
        (content as? any SettingsContentIdentityProviding)?.settingsContentIdentity
    }
    var body: some View { content }
    func makeNodes() -> [SettingsNode] { makeNodes(in: .shared) }
    func makeNodes(in scope: SettingsContentScope) -> [SettingsNode] {
        applyingMetadata(to: content.makeNodes(in: scope))
    }

    private func applyingMetadata(to nodes: [SettingsNode]) -> [SettingsNode] {
        nodes.map { node in
            var search = node.searchMetadata
            search.title = metadata.title ?? search.title
            search.systemImage = metadata.systemImage ?? search.systemImage
            search.terms += metadata.terms
            search.isResult = metadata.isResult ?? search.isResult
            search.kind = metadata.kind ?? search.kind
            search.selection = metadata.selection ?? search.selection
            switch node {
            case .group(let id, let title, let image, let tags, let presentation, let children, let included, _):
                return .group(id: id, title: title, systemImage: image, tags: tags,
                              presentation: presentation, children: children, searchable: included, search: search)
            case .item(let id, let title, let tags, let included, _):
                return .item(id: id, title: title, tags: tags, searchable: included, search: search)
            }
        }
    }
}

extension SearchEntryContent: SettingsIndexPartitioning {
    func makeIndexPlan(in scope: SettingsContentScope) -> SettingsIndexPlan {
        let parentID = scope.parentID
        let included = scope.isIncludedInSearch
        return SettingsIndexPlan(children: [{ registry in
            settingsIndexPlan(for: content, in: SettingsContentScope(
                registry: registry, parentID: parentID, isIncludedInSearch: included
            ))
        }]) { children, _ in applyingMetadata(to: children.flatMap { $0 }) }
    }
}
