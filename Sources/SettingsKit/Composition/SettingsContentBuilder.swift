import SwiftUI

// MARK: - Result Builder

/// Result builder for declaratively composing settings content.
///
/// ``SettingsContainer/settingsBody`` and ``SettingsGroup`` content closures apply this builder automatically. Apply `@SettingsContentBuilder` explicitly to the `body` of a custom ``SettingsContent`` type when it contains multiple top-level settings expressions.
@resultBuilder
public struct SettingsContentBuilder {
    /// Combines a variadic list of settings content into one content group.
    ///
    /// - Parameter components: The content values declared in the builder block.
    /// - Returns: A group that renders and indexes each component in order.
    @MainActor
    public static func buildBlock(_ components: any SettingsContent...) -> SettingsContentGroup {
        SettingsContentGroup(Array(components))
    }

    /// Combines content produced by a loop.
    ///
    /// - Parameter components: The settings content produced by loop iterations.
    /// - Returns: A group containing the flattened iteration content.
    @MainActor
    public static func buildArray(_ components: [any SettingsContent]) -> SettingsContentGroup {
        SettingsContentGroup(components)
    }

    /// Represents optional settings content.
    ///
    /// - Parameter component: The conditionally produced content, if present.
    /// - Returns: The content or an empty settings placeholder.
    public static func buildOptional(_ component: (any SettingsContent)?) -> any SettingsContent {
        component ?? EmptySettingsContent()
    }

    /// Selects the first branch of a conditional declaration.
    ///
    /// - Parameter component: The content produced by the first branch.
    /// - Returns: The selected content.
    public static func buildEither(first component: any SettingsContent) -> any SettingsContent {
        component
    }

    /// Selects the second branch of a conditional declaration.
    ///
    /// - Parameter component: The content produced by the second branch.
    /// - Returns: The selected content.
    public static func buildEither(second component: any SettingsContent) -> any SettingsContent {
        component
    }

    /// Passes existing settings content through the builder.
    ///
    /// - Parameter expression: A value that already conforms to ``SettingsContent``.
    /// - Returns: The original settings content.
    @preconcurrency
    public static func buildExpression(_ expression: any SettingsContent) -> any SettingsContent {
        expression
    }

    /// Includes an ordinary SwiftUI view without adding search metadata.
    ///
    /// Use `.indexed(...)` to make the view searchable. Preserve concrete
    /// settings content when its nested hierarchy must be indexed.
    @preconcurrency
    public static func buildExpression<V: View>(_ view: V) -> any SettingsContent {
        ViewWrapper(view)
    }
}

// MARK: - Content Group

/// A type-erased collection of settings content values.
///
/// The result builder uses this type to preserve declaration order while rendering and indexing heterogeneous ``SettingsContent`` values.
public struct SettingsContentGroup: SettingsContent {
    let items: [any SettingsContent]

    /// Creates a content group.
    ///
    /// - Parameter items: The heterogeneous content values to group.
    public init(_ items: [any SettingsContent]) {
        self.items = items
    }

    /// The settings content rendered in declaration order.
    public var body: some View {
        ForEach(renderItems) { item in
            AnyView(item.content)
        }
    }

    /// SwiftUI must not identify heterogeneous settings solely by their array position. A settings shell can replace one hierarchy with another (tabs are a common example), and positional identity would make controls in the new hierarchy inherit the view state and animations of the old one.
    var renderItems: [SettingsContentRenderItem] {
        var occurrences: [AnyHashable: Int] = [:]

        return items.enumerated().map { index, content in
            if let semanticID = (content as? any SettingsContentIdentityProviding)?.settingsContentIdentity {
                let occurrence = occurrences[semanticID, default: 0]
                occurrences[semanticID] = occurrence + 1
                return SettingsContentRenderItem(
                    id: .semantic(semanticID, occurrence: occurrence),
                    content: content
                )
            }

            return SettingsContentRenderItem(id: .position(index), content: content)
        }
    }

    /// Builds child metadata using the shared registration scope.
    ///
    /// - Returns: The flattened nodes from all grouped content.
    public func makeNodes() -> [SettingsNode] {
        makeNodes(in: .shared)
    }

    /// Builds child metadata in a host-local registration scope.
    ///
    /// - Parameter scope: The scope forwarded to every grouped value.
    /// - Returns: The flattened nodes from all grouped content.
    public func makeNodes(in scope: SettingsContentScope) -> [SettingsNode] {
        items.flatMap { $0.makeNodes(in: scope) }
    }
}

/// Internal semantic identity used by the result builder when rendering type-erased `SettingsContent` values.
@MainActor
protocol SettingsContentIdentityProviding {
    var settingsContentIdentity: AnyHashable? { get }
}

enum SettingsContentRenderID: Hashable {
    case semantic(AnyHashable, occurrence: Int)
    case position(Int)
}

struct SettingsContentRenderItem: Identifiable {
    let id: SettingsContentRenderID
    let content: any SettingsContent
}

// MARK: - Helper Types

/// Empty content for conditionals
struct EmptySettingsContent: SettingsContent {
    var body: some View {
        EmptyView()
    }

    func makeNodes() -> [SettingsNode] {
        []
    }

    func makeNodes(in scope: SettingsContentScope) -> [SettingsNode] {
        []
    }
}

extension SettingsContentGroup: SettingsIndexPartitioning {
    func makeIndexPlan(in scope: SettingsContentScope) -> SettingsIndexPlan {
        let parentID = scope.parentID
        let included = scope.isIncludedInSearch
        return SettingsIndexPlan(children: items.map { item in
            { registry in
                settingsIndexPlan(for: item, in: SettingsContentScope(
                    registry: registry, parentID: parentID, isIncludedInSearch: included
                ))
            }
        }) { children, _ in children.flatMap { $0 } }
    }
}
