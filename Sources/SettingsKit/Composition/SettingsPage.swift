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

/// A section within a page, with an optional title.
///
/// Use `SettingsSection { ... }` to keep section separation without a header.
/// A supplied title is searchable by default and supplies context for child
/// entries. Use `.settingsSearchEntry(isResult: false)` to suppress only the
/// section's own result.
public struct SettingsSection<Content: SettingsContent>: SettingsContent, SettingsContentIdentityProviding {
    private var group: SettingsGroup<Content>
    var settingsContentIdentity: AnyHashable? { group.settingsContentIdentity }

    public init(_ title: String, systemImage: String? = nil, footer: String? = nil,
                @SettingsContentBuilder content: @escaping () -> Content) {
        group = SettingsGroup(title, .inline, systemImage: systemImage, footer: footer, content: content)
    }

    /// Creates a section without a header, retaining its footer and indexed children.
    ///
    /// Separate declarations have distinct identities that survive rebuilding the
    /// hierarchy. For repeated sections from the same declaration, supply a model
    /// identity with `settingsID(_:)`.
    public init(systemImage: String? = nil, footer: String? = nil,
                fileID: String = #fileID, line: UInt = #line, column: UInt = #column,
                @SettingsContentBuilder content: @escaping () -> Content) {
        group = SettingsGroup("", .inline, systemImage: systemImage, footer: footer, content: content)
            .settingsID("SettingsSection/\(fileID):\(line):\(column)")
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
