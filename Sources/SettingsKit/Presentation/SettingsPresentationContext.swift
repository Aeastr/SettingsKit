import SwiftUI

/// The presentation values SettingsKit provides to an app-owned settings shell.
///
/// The context keeps SettingsKit's indexing, search, and route content while the caller decides where navigation containers, toolbars, tabs, and search UI live.
public struct SettingsPresentationContext: @unchecked Sendable {
    /// The title supplied to the host.
    public let title: String

    /// A binding to the active settings search query.
    public let searchText: Binding<String>

    /// A binding to the host's programmatic navigation path.
    public let navigationPath: Binding<NavigationPath>

    /// The first destination for split navigation or a title-based navigation request.
    /// Stack-style `open` puts the complete route in `navigationPath` instead.
    public let selectedGroup: Binding<SettingsGroupConfiguration?>

    /// The complete metadata tree built from the settings container.
    public let nodes: [SettingsNode]

    /// The ordered results for the current search query.
    public let searchResults: [SettingsSearchResult]

    #if os(macOS) || os(iOS)
    /// Up to eight recently visited pages, newest first, for this host's session.
    /// Includes successful routes and mounted page content, including native links
    /// and Back/Forward. Removed pages and pages excluded from search are omitted.
    /// Render these as suggestions when an empty search field has focus.
    public let recentPages: [SettingsSearchResult]
    #endif

    /// The unfiltered, live settings hierarchy.
    public let rootContent: AnyView

    /// The pending location to reveal after the destination content mounts.
    public let revealRequest: SettingsRevealRequest?
    private let navigationActions: SettingsNavigationActions
    private let openDestination: (SettingsDestination, SettingsNavigationStyle) -> Bool
    private let finishReveal: (UUID) -> Void
    private let makeGroupConfiguration: (SettingsNode) -> SettingsGroupConfiguration?
    private let makeIndexedView: (SettingsNode) -> AnyView?

    init(
        title: String,
        searchText: Binding<String>,
        navigationPath: Binding<NavigationPath>,
        selectedGroup: Binding<SettingsGroupConfiguration?>,
        nodes: [SettingsNode],
        searchResults: [SettingsSearchResult],
        recentPages: [SettingsSearchResult] = [],
        rootContent: AnyView,
        revealRequest: SettingsRevealRequest? = nil,
        navigationActions: SettingsNavigationActions = .unavailable,
        openDestination: @escaping (SettingsDestination, SettingsNavigationStyle) -> Bool = { _, _ in false },
        finishReveal: @escaping (UUID) -> Void = { _ in },
        makeGroupConfiguration: @escaping (SettingsNode) -> SettingsGroupConfiguration?,
        makeIndexedView: @escaping (SettingsNode) -> AnyView?
    ) {
        self.title = title
        self.searchText = searchText
        self.navigationPath = navigationPath
        self.selectedGroup = selectedGroup
        self.nodes = nodes
        self.searchResults = searchResults
        #if os(macOS) || os(iOS)
        self.recentPages = recentPages
        #endif
        self.rootContent = rootContent
        self.revealRequest = revealRequest
        self.navigationActions = navigationActions
        self.openDestination = openDestination
        self.finishReveal = finishReveal
        self.makeGroupConfiguration = makeGroupConfiguration
        self.makeIndexedView = makeIndexedView
    }

    /// Whether the user currently has a non-empty search query.
    public var isSearching: Bool {
        !searchText.wrappedValue.isEmpty
    }

    /// Whether this host has an earlier navigation location to restore.
    public var canGoBack: Bool { navigationActions.canGoBack }

    /// Whether this host has a later navigation location to restore.
    public var canGoForward: Bool { navigationActions.canGoForward }

    /// Restores the previous category and nested path, clearing search and pending reveal.
    /// Returns `false` when no earlier location is available.
    @discardableResult
    public func goBack() -> Bool { navigationActions.goBack() }

    /// Restores the next category and nested path, clearing search and pending reveal.
    /// Returns `false` when no later location is available.
    @discardableResult
    public func goForward() -> Bool { navigationActions.goForward() }

    /// Opens a validated route using the app's navigation topology. Returns
    /// false if a dynamic index no longer contains the destination or anchor.
    @discardableResult
    public func open(_ destination: SettingsDestination, style: SettingsNavigationStyle = .stack) -> Bool {
        openDestination(destination, style)
    }

    /// Clears only the command the app actually handled, preserving newer ones.
    public func completeReveal(_ request: SettingsRevealRequest) {
        finishReveal(request.id)
    }

    /// Resolves a metadata group into live destination content for this host.
    public func groupConfiguration(for node: SettingsNode) -> SettingsGroupConfiguration? {
        makeGroupConfiguration(node)
    }

    /// Resolves original content for an app-owned settings layout. Search rows
    /// should navigate using result destinations.
    public func indexedView(for node: SettingsNode) -> AnyView? {
        makeIndexedView(node)
    }

}
