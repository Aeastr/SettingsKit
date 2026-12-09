import SwiftUI

// MARK: - Environment

/// Environment key for settings search.
struct SettingsSearchKey: EnvironmentKey {
    nonisolated(unsafe) static let defaultValue: AnySettingsSearch = AnySettingsSearch(DefaultSettingsSearch())
}

extension EnvironmentValues {
    var settingsSearch: AnySettingsSearch {
        get { self[SettingsSearchKey.self] }
        set { self[SettingsSearchKey.self] = newValue }
    }
}

// MARK: - Type Erasure

/// A type-erased settings search.
public struct AnySettingsSearch {
    private let _search: ([SettingsNode], String) -> [SettingsSearchResult]

    /// Erases a concrete search implementation.
    ///
    /// - Parameter search: The search implementation to wrap.
    public init<S: SettingsSearch>(_ search: S) {
        _search = { nodes, query in
            search.search(nodes: nodes, query: query)
        }
    }

    /// Searches a settings hierarchy with the wrapped implementation.
    ///
    /// - Parameters:
    ///   - nodes: The metadata hierarchy to search.
    ///   - query: The user's search query.
    /// - Returns: The ordered matching results.
    public func search(nodes: [SettingsNode], query: String) -> [SettingsSearchResult] {
        _search(nodes, query)
    }
}

// MARK: - View Extension

public extension View {
    /// Sets the search implementation for settings in this view hierarchy.
    ///
    /// - Parameter search: The implementation used to match and rank nodes.
    /// - Returns: A view with the search implementation in its environment.
    func settingsSearch<S: SettingsSearch>(_ search: S) -> some View {
        environment(\.settingsSearch, AnySettingsSearch(search))
    }
}

// MARK: - Static Convenience

public extension SettingsSearch where Self == DefaultSettingsSearch {
    /// The built-in relevance-ranked settings search.
    static var `default`: DefaultSettingsSearch {
        DefaultSettingsSearch()
    }
}
