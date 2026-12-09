import SwiftUI

public extension SettingsContent {
    /// Excludes this content and its descendants from settings search.
    ///
    /// Normal rendering, bindings, and identity remain unchanged. Apply
    /// this after `indexed`, `settingsID` or `settingsTags`. Exclusion wins over
    /// any indexed descendants. Ordinary SwiftUI views are already unindexed.
    func unindexed() -> some SettingsContent {
        UnindexedSettingsContent(content: self)
    }
}

private struct UnindexedSettingsContent<Content: SettingsContent>: SettingsContent,
    SettingsContentIdentityProviding {
    let content: Content

    var settingsContentIdentity: AnyHashable? {
        (content as? any SettingsContentIdentityProviding)?.settingsContentIdentity
    }

    var body: some View {
        content
    }

    func makeNodes() -> [SettingsNode] { makeNodes(in: .shared) }

    func makeNodes(in scope: SettingsContentScope) -> [SettingsNode] {
        content.makeNodes(in: scope).map { $0.excludedFromIndex(in: scope.registry) }
    }
}

extension UnindexedSettingsContent: SettingsIndexPartitioning {
    func makeIndexPlan(in scope: SettingsContentScope) -> SettingsIndexPlan {
        let parentID = scope.parentID
        return SettingsIndexPlan(children: [{ registry in
            settingsIndexPlan(for: content, in: SettingsContentScope(
                registry: registry, parentID: parentID, isIncludedInSearch: false
            ))
        }]) { children, _ in children.flatMap { $0 } }
    }
}
