import Foundation

// MARK: - Protocol

/// A type that defines how settings search behaves.
public protocol SettingsSearch {
    /// Searches through settings nodes and returns matching results.
    /// - Parameters:
    ///   - nodes: The settings tree to search through
    ///   - query: The search query string
    /// - Returns: Array of search results, sorted by relevance
    func search(nodes: [SettingsNode], query: String) -> [SettingsSearchResult]
}
