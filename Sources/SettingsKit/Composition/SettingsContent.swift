import SwiftUI

/// Content that can participate in a settings hierarchy and metadata index.
///
/// Conformance to `View` lets SwiftUI install state and environment property wrappers normally. Built-in groups and indexed controls also produce ``SettingsNode`` metadata used by navigation and search.
///
/// A custom conformance whose `body` contains multiple top-level settings expressions must apply ``SettingsContentBuilder`` explicitly:
///
/// ```swift
/// struct AccountSettings: SettingsContent {
///     @SettingsContentBuilder
///     var body: some SettingsContent {
///         SettingsPage("Profile") { /* ... */ }
///         SettingsPage("Security") { /* ... */ }
///     }
/// }
/// ```
///
/// Without the annotation, the inherited SwiftUI `ViewBuilder` combines those expressions into a `TupleView`, which does not conform to `SettingsContent`. The annotation is unnecessary for a single top-level expression, for ``SettingsContainer/settingsBody``, or inside a ``SettingsGroup`` content closure.
public protocol SettingsContent: View {
    /// Converts this content into metadata using the shared registration scope.
    ///
    /// - Returns: The nodes contributed by this content.
    func makeNodes() -> [SettingsNode]

    /// Converts this content into nodes using a host-local registration scope.
    ///
    /// The default implementation forwards to a body that conforms to `SettingsContent`.
    /// A custom renderer with a plain SwiftUI body must implement this method and
    /// forward the supplied scope to its semantic settings content. The host
    /// tracks observable reads during this hook and caches its complete result
    /// as one contribution, independently of sibling contributions.
    ///
    /// - Parameter scope: The scope receiving registrations for live views.
    /// - Returns: The nodes contributed by this content.
    func makeNodes(in scope: SettingsContentScope) -> [SettingsNode]
}

public extension SettingsContent {
    /// Default implementation that extracts nodes from the body.
    ///
    /// This allows you to create custom `SettingsContent` types without manually implementing `makeNodes()`:
    ///
    /// ```swift
    /// struct ProfileSettingsGroup: SettingsContent {
    ///     @Binding var name: String
    ///     @Binding var email: String
    ///
    ///     var body: some SettingsContent {
    ///         SettingsPage("Profile") {
    ///             TextField("Name", text: $name)
    ///             TextField("Email", text: $email)
    ///                 .indexed("Email", tags: ["contact"])
    ///         }
    ///     }
    /// }
    /// ```
    func makeNodes() -> [SettingsNode] {
        if let content = body as? any SettingsContent {
            return content.makeNodes()
        }
        return []
    }

    /// Extracts nodes from the content's body using the supplied scope.
    ///
    /// - Parameter scope: The scope forwarded to nested settings content.
    /// - Returns: The nodes contributed by the nested body, or an empty array.
    func makeNodes(in scope: SettingsContentScope) -> [SettingsNode] {
        if let content = body as? any SettingsContent {
            return content.makeNodes(in: scope)
        }
        return []
    }
}
