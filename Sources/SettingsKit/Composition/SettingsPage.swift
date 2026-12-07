import SwiftUI

/// A settings destination. Its content is indexed without presenting the page.
public struct SettingsPage<Content: SettingsContent>: SettingsContent, SettingsContentIdentityProviding {
    private var group: SettingsGroup<Content>
    var settingsContentIdentity: AnyHashable? { group.settingsContentIdentity }

    public init(_ title: String, systemImage: String? = nil,
                @SettingsContentBuilder content: @escaping () -> Content) {
        group = SettingsGroup(title, .navigation, systemImage: systemImage, content: content)
    }

    public var body: some View { group }
    /// Live children in the indexed scope for app-owned page or section layouts.
    public var scopedContent: some View { group.scopedContent }
    public func makeNodes() -> [SettingsNode] { group.makeNodes() }
    public func makeNodes(in scope: SettingsContentScope) -> [SettingsNode] { group.makeNodes(in: scope) }

    public func settingsID(_ value: String) -> Self {
        var copy = self
        copy.group = group.settingsID(value)
        return copy
    }

    public func settingsTags(_ tags: [String]) -> Self {
        var copy = self
        copy.group = group.settingsTags(tags)
        return copy
    }
}

/// A section within a page. Its title is searchable by default and supplies
/// context for child entries. Use `.settingsSearchEntry(isResult: false)` to
/// suppress only the section's own result.
public struct SettingsSection<Content: SettingsContent>: SettingsContent, SettingsContentIdentityProviding {
    private var group: SettingsGroup<Content>
    var settingsContentIdentity: AnyHashable? { group.settingsContentIdentity }

    public init(_ title: String = "", systemImage: String? = nil, footer: String? = nil,
                @SettingsContentBuilder content: @escaping () -> Content) {
        group = SettingsGroup(title, .inline, systemImage: systemImage, footer: footer, content: content)
    }

    public var body: some View { group }
    /// Live children in the indexed scope for app-owned page or section layouts.
    public var scopedContent: some View { group.scopedContent }
    public func makeNodes() -> [SettingsNode] { group.makeNodes() }
    public func makeNodes(in scope: SettingsContentScope) -> [SettingsNode] { group.makeNodes(in: scope) }

    public func settingsID(_ value: String) -> Self {
        var copy = self
        copy.group = group.settingsID(value)
        return copy
    }

    public func settingsTags(_ tags: [String]) -> Self {
        var copy = self
        copy.group = group.settingsTags(tags)
        return copy
    }
}


extension SettingsPage: SettingsIndexPartitioning {
    func makeIndexPlan(in scope: SettingsContentScope) -> SettingsIndexPlan {
        group.makeIndexPlan(in: scope)
    }
}

extension SettingsSection: SettingsIndexPartitioning {
    func makeIndexPlan(in scope: SettingsContentScope) -> SettingsIndexPlan {
        group.makeIndexPlan(in: scope)
    }
}
