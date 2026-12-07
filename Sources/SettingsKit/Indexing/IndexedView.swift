import SwiftUI

/// A reusable collection of search keywords.
public protocol SettingsTagSet {
    /// The keywords contributed by this set.
    var tags: [String] { get }
}

/// Search keywords supplied as an array.
public struct Tags: SettingsTagSet {
    /// The keywords in the set.
    public let tags: [String]

    /// Creates a keyword set.
    public init(_ tags: [String]) {
        self.tags = tags
    }
}

public extension View {
    /// Makes this view searchable by an explicit title.
    ///
    /// Results identify this setting and a route to its normal UI. Supply an
    /// explicit title because SwiftUI views do not expose their labels for indexing.
    func indexed(_ title: String) -> some SettingsContent {
        ViewWrapper(self, title: title)
    }

    /// Makes this view searchable by title and additional keywords.
    ///
    /// - Parameters:
    ///   - title: The primary search title.
    ///   - tags: Additional matching keywords.
    ///   - id: A stable model key distinguishing same-named siblings.
    func indexed(_ title: String, tags: [String], id: String? = nil) -> some SettingsContent {
        ViewWrapper(self, title: title, tags: tags, id: id)
    }

    /// Makes this view searchable by keywords, using the first as its title.
    /// Keep the first keyword stable because it also contributes to identity.
    func indexed(tags: [String]) -> some SettingsContent {
        ViewWrapper(self, tags: tags)
    }

    /// Makes this view searchable using a reusable keyword set.
    func indexed(tagSet: some SettingsTagSet) -> some SettingsContent {
        ViewWrapper(self, tags: tagSet.tags)
    }

    /// Makes this view searchable by title and a reusable keyword set.
    func indexed(_ title: String, tagSet: some SettingsTagSet) -> some SettingsContent {
        ViewWrapper(self, title: title, tags: tagSet.tags)
    }

    /// Makes this view searchable by title and the combined keyword sets.
    func indexed(_ title: String, tagSets: any SettingsTagSet...) -> some SettingsContent {
        ViewWrapper(self, title: title, tags: tagSets.flatMap { $0.tags })
    }
}
