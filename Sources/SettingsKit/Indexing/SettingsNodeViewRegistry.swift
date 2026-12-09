import CryptoKit
import SwiftUI
import Observation

/// The rendering scope supplied when SettingsKit builds a metadata index.
///
/// Custom `SettingsContent` normally relies on the default implementation of `makeNodes(in:)`. The scope exists so advanced conformances can forward the same host-local registration scope to nested settings content.
///
/// A scope deliberately exposes no registry operations publicly. Pass the value unchanged when recursively building child metadata.
public struct SettingsContentScope {
    let registry: SettingsNodeViewRegistry
    let parentID: UUID?
    let isIncludedInSearch: Bool

    init(registry: SettingsNodeViewRegistry, parentID: UUID? = nil, isIncludedInSearch: Bool = true) {
        self.registry = registry
        self.parentID = parentID
        self.isIncludedInSearch = isIncludedInSearch
    }

    func scopedID(_ id: UUID) -> UUID {
        guard let parentID else { return id }
        return Self.identity(parentID.uuidString + "/" + id.uuidString)
    }

    static func identity(_ value: String) -> UUID {
        // Swift's Hasher is seeded per process. Persisted index routes need
        // the same identifiers in the generator and in the consuming app.
        let bytes = Array(SHA256.hash(data: Data(value.utf8)).prefix(16))
        return UUID(uuid: (bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
                           bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]))
    }

    static var shared: SettingsContentScope {
        SettingsContentScope(registry: .shared)
    }
}

@Observable
final class SettingsNodeViewRegistry {
    nonisolated(unsafe) static let shared = SettingsNodeViewRegistry()

    private var viewBuilders: [UUID: () -> AnyView] = [:]
    private var groupFooters: [UUID: String] = [:]
    private var indexedChildren: [UUID: [SettingsNode]] = [:]

    init() {}

    /// Register a view builder for a node ID
    func register(id: UUID, builder: @escaping () -> AnyView) {
        viewBuilders[id] = builder
    }

    /// Get the view for a node ID
    func view(for id: UUID) -> AnyView? {
        viewBuilders[id]?()
    }

    func registerFooter(_ footer: String?, for id: UUID) {
        groupFooters[id] = footer
    }

    func footer(for id: UUID) -> String? {
        groupFooters[id]
    }

    func registerChildren(_ children: [SettingsNode], for id: UUID) {
        indexedChildren[id] = children
    }

    func children(for id: UUID) -> [SettingsNode]? {
        indexedChildren[id]
    }

    /// Replace only the registrations owned by one index branch.
    func remove(_ contribution: SettingsNodeViewRegistry) {
        for id in contribution.viewBuilders.keys { viewBuilders[id] = nil }
        for id in contribution.groupFooters.keys { groupFooters[id] = nil }
        for id in contribution.indexedChildren.keys { indexedChildren[id] = nil }
    }

    func merge(_ contribution: SettingsNodeViewRegistry) {
        if !contribution.viewBuilders.isEmpty {
            viewBuilders.merge(contribution.viewBuilders) { _, new in new }
        }
        if !contribution.groupFooters.isEmpty {
            groupFooters.merge(contribution.groupFooters) { _, new in new }
        }
        if !contribution.indexedChildren.isEmpty {
            indexedChildren.merge(contribution.indexedChildren) { _, new in new }
        }
    }

    /// Clear all registered views (useful for cleanup)
    func clear() {
        viewBuilders.removeAll()
        indexedChildren.removeAll()
        groupFooters.removeAll()
    }
}

private struct SettingsNodeViewRegistryKey: EnvironmentKey {
    nonisolated(unsafe) static let defaultValue = SettingsNodeViewRegistry.shared
}

// A mounted destination may have been created from an earlier declaration.
// The host supplies its latest registry through the environment.
private struct SettingsDestinationViewRegistryKey: EnvironmentKey {
    static var defaultValue: SettingsNodeViewRegistry? { nil }
}

private struct SettingsIndexParentKey: EnvironmentKey {
    static let defaultValue: UUID? = nil
}

extension EnvironmentValues {
    var settingsDestinationViewRegistry: SettingsNodeViewRegistry? {
        get { self[SettingsDestinationViewRegistryKey.self] }
        set { self[SettingsDestinationViewRegistryKey.self] = newValue }
    }

    var settingsIndexParentID: UUID? {
        get { self[SettingsIndexParentKey.self] }
        set { self[SettingsIndexParentKey.self] = newValue }
    }
    var settingsNodeViewRegistry: SettingsNodeViewRegistry {
        get { self[SettingsNodeViewRegistryKey.self] }
        set { self[SettingsNodeViewRegistryKey.self] = newValue }
    }
}
