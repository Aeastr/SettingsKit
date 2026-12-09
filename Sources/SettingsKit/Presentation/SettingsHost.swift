import SwiftUI

/// The presentation-neutral entry point for a settings container.
///
/// `SettingsHost` tracks declaration branches independently and updates affected
/// metadata and registrations automatically. Search and navigation state live in
/// a separate child view, so interactions reuse the current snapshot. Its content
/// closure owns all visible presentation.
/// See <doc:SettingsKitArchitecture> for update triggers and indexing costs.
///
/// ```swift
/// SettingsHost(container: AppSettings()) { context in
///     NavigationStack(path: context.navigationPath) {
///         ScrollView {
///             if context.isSearching {
///                 ForEach(context.searchResults) { result in
///                     Button(result.entry.searchTitle) { context.open(result.destination) }
///                 }
///             } else {
///                 context.rootContent
///             }
///         }
///         .searchable(text: context.searchText)
///         .navigationDestination(for: SettingsGroupConfiguration.self) { group in
///             ScrollView { group.content }
///         }
///     }
/// }
/// ```
public struct SettingsHost<Container: SettingsContainer, Body: View>: View {
    private let container: Container
    private let title: String
    private let navigationRequest: SettingsNavigationRequest?
    private let onNavigationResult: (@MainActor (SettingsNavigationRequest, Bool) -> Void)?
    private let makeBody: (SettingsPresentationContext) -> Body

    private let declarationID = UUID()
    @State private var index = SettingsIndexStore()
    private let initialSearchText: String

    /// Creates a presentation-neutral settings host.
    ///
    /// - Parameters:
    ///   - container: The settings hierarchy to index and render.
    ///   - title: The title exposed through the presentation context.
    ///   - initialSearchText: The initial value of the host's search query.
    ///   - navigationRequest: An optional request selecting a root group and nested pages.
    ///   - onNavigationResult: Reports whether the request resolved unambiguously.
    ///   - content: A closure that builds the app-owned presentation from the current context.
    public init(
        container: Container,
        title: String = "Settings",
        initialSearchText: String = "",
        navigationRequest: SettingsNavigationRequest? = nil,
        onNavigationResult: (@MainActor (SettingsNavigationRequest, Bool) -> Void)? = nil,
        @ViewBuilder content: @escaping (SettingsPresentationContext) -> Body
    ) {
        self.container = container
        self.title = title
        self.navigationRequest = navigationRequest
        self.onNavigationResult = onNavigationResult
        self.makeBody = content
        self.initialSearchText = initialSearchText
    }

    /// The app-owned presentation populated with SettingsKit runtime values.
    public var body: some View {
        SettingsHostRuntime(
            index: index,
            title: title,
            initialSearchText: initialSearchText,
            navigationRequest: navigationRequest,
            onNavigationResult: onNavigationResult,
            makeBody: makeBody
        )
        .onChange(of: declarationID, initial: true) { _, _ in
            index.setContainer(container)
        }
    }

}

/// Owns interaction state below the declaration reader. Updating a query,
/// navigation, or reveal command cannot invalidate the parent's index work.
private struct SettingsHostRuntime<Body: View>: View {
    let index: SettingsIndexStore
    let title: String
    let navigationRequest: SettingsNavigationRequest?
    let onNavigationResult: (@MainActor (SettingsNavigationRequest, Bool) -> Void)?
    let makeBody: (SettingsPresentationContext) -> Body

    #if os(macOS) || os(iOS)
    @State private var recentPages = SettingsRecentPages()
    #endif
    @State private var searchText: String
    @State private var revealRequest: SettingsRevealRequest?
    @State private var navigationPath = NavigationPath()
    @State private var selectedGroup: SettingsGroupConfiguration?
    @State private var history = SettingsNavigationHistory(
        initialLocation: SettingsNavigationLocation(group: nil, path: NavigationPath())
    )
    @State private var navigationVisibility = SettingsNavigationVisibility()
    @Environment(\.settingsSearch) private var search
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        index: SettingsIndexStore,
        title: String,
        initialSearchText: String,
        navigationRequest: SettingsNavigationRequest?,
        onNavigationResult: (@MainActor (SettingsNavigationRequest, Bool) -> Void)?,
        makeBody: @escaping (SettingsPresentationContext) -> Body
    ) {
        self.index = index
        self.title = title
        self.navigationRequest = navigationRequest
        self.onNavigationResult = onNavigationResult
        self.makeBody = makeBody
        _searchText = State(initialValue: initialSearchText)
    }

    var body: some View {
        let snapshot = index.snapshot
        let nodes = snapshot.nodes
        let registry = index.registry
        let results = searchResults(in: nodes)
        #if os(macOS) || os(iOS)
        let recentResults = recentPages.results(in: nodes)
        #else
        let recentResults: [SettingsSearchResult] = []
        #endif
        let rootContent = AnyView(
            snapshot.rootContent
                .environment(\.settingsNodeViewRegistry, registry)
        )
        makeBody(
            SettingsPresentationContext(
                title: title,
                searchText: $searchText,
                navigationPath: navigationBinding,
                selectedGroup: $selectedGroup,
                nodes: nodes,
                searchResults: results,
                recentPages: recentResults,
                rootContent: rootContent,
                revealRequest: revealRequest,
                navigationActions: navigationActions,
                openDestination: { destination, style in
                    open(destination, style: style, in: nodes, registry: registry)
                },
                finishReveal: { id in
                    if revealRequest?.id == id { revealRequest = nil }
                },
                makeGroupConfiguration: { node in
                    guard node.isGroup else { return nil }
                    return node.asGroupConfiguration(registry: registry)
                },
                makeIndexedView: { node in
                    registry.view(for: node.id)
                }
            )
        )
        .environment(\.settingsNodeViewRegistry, registry)
        .environment(\.settingsDestinationViewRegistry, registry)
        .environment(\.settingsNavigationActions, navigationActions)
        #if os(macOS) || os(iOS)
        .environment(\.settingsPageVisit) { id in
            recordRecentPage(id, in: nodes)
        }
        #endif
        .onChange(of: location) { previous, next in
            record(next, after: previous)
        }
        .onChange(of: SettingsNavigationResolution(
            requestID: navigationRequest?.id,
            pageIDs: navigationRequest?.resolve(in: nodes)?.map(\.id),
            hasEntries: !nodes.isEmpty
        ), initial: true) { _, _ in
            openNavigationRequest(in: nodes, registry: registry)
        }
    }

    private func openNavigationRequest(in nodes: [SettingsNode], registry: SettingsNodeViewRegistry) {
        guard let navigationRequest, !nodes.isEmpty else { return }
        guard let destinations = navigationRequest.resolve(in: nodes) else {
            onNavigationResult?(navigationRequest, false)
            return
        }
        #if os(macOS) || os(iOS)
        if let page = destinations.last { recordRecentPage(page.id, in: nodes) }
        #endif
        revealRequest = nil
        var path = NavigationPath()
        for destination in destinations.dropFirst() {
            path.append(destination.asGroupConfiguration(registry: registry))
        }
        visit(SettingsNavigationLocation(group: destinations[0].asGroupConfiguration(registry: registry), path: path))
        onNavigationResult?(navigationRequest, true)
    }

    private func open(
        _ destination: SettingsDestination,
        style: SettingsNavigationStyle,
        in nodes: [SettingsNode],
        registry: SettingsNodeViewRegistry
    ) -> Bool {
        guard let pages = destination.resolve(in: nodes) else { return false }
        #if os(macOS) || os(iOS)
        if let page = pages.last { recordRecentPage(page.id, in: nodes) }
        #endif
        let configurations = pages.map { $0.asGroupConfiguration(registry: registry) }
        var path = NavigationPath()
        let pathPages = style == .split ? Array(configurations.dropFirst()) : configurations
        for page in pathPages { path.append(page) }
        visit(SettingsNavigationLocation(group: style == .split ? configurations.first : nil, path: path))
        revealRequest = destination.revealID.map {
            SettingsRevealRequest(pageID: pages.last?.id, targetID: $0)
        }
        searchText = ""
        return true
    }

    #if os(macOS) || os(iOS)
    private func recordRecentPage(_ id: UUID, in nodes: [SettingsNode]) {
        func containsPage(_ nodes: [SettingsNode]) -> Bool {
            nodes.contains { node in
                node.isIncludedInSearch && (
                    (node.id == id && node.kind == .page && node.isSearchable)
                    || containsPage(node.children ?? [])
                )
            }
        }
        if containsPage(nodes) { recentPages.record(id) }
    }
    #endif

    private func searchResults(in nodes: [SettingsNode]) -> [SettingsSearchResult] {
        guard !searchText.isEmpty else { return [] }
        return search.search(nodes: nodes, query: searchText)
    }

    private var location: SettingsNavigationLocation {
        SettingsNavigationLocation(group: selectedGroup, path: navigationPath)
    }

    /// Record stack changes at the binding write, before the transition completes
    /// and before a returning destination's lifecycle callbacks run.
    private var navigationBinding: Binding<NavigationPath> {
        Binding {
            navigationPath
        } set: { path in
            record(SettingsNavigationLocation(group: selectedGroup, path: path), after: location)
            navigationPath = path
        }
    }

    private func record(_ next: SettingsNavigationLocation, after previous: SettingsNavigationLocation) {
        guard history.current != next else { return }
        history.record(
            next,
            isBackNavigation: previous.group == next.group && next.path.count < previous.path.count,
            replacingInitialLocation: previous.isRoot && next.group != nil
        )
        updateNavigationVisibility()
    }

    private var navigationActions: SettingsNavigationActions {
        SettingsNavigationActions(
            canGoBack: history.canGoBack,
            canGoForward: history.canGoForward,
            goBack: {
                guard let destination = history.goBack() else { return false }
                restore(destination)
                return true
            },
            goForward: {
                guard let destination = history.goForward() else { return false }
                restore(destination)
                return true
            },
            visibility: navigationVisibility
        )
    }

    /// Explicit routes are new visits even when they happen to open an ancestor.
    /// Record them before SwiftUI observes the shorter path as a native Back action.
    private func visit(_ destination: SettingsNavigationLocation) {
        let previous = location
        if history.current != destination {
            history.record(destination, replacingInitialLocation: previous.isRoot && destination.group != nil)
            updateNavigationVisibility()
        }
        selectedGroup = destination.group
        navigationPath = destination.path
    }

    private func restore(_ destination: SettingsNavigationLocation) {
        updateNavigationVisibility()
        revealRequest = nil
        searchText = ""
        selectedGroup = destination.group
        navigationPath = destination.path
    }

    private func updateNavigationVisibility() {
        let showsForward = history.canGoForward
        guard navigationVisibility.showsForward != showsForward else { return }
        withAnimation(reduceMotion ? nil : .default) {
            navigationVisibility.showsForward = showsForward
        }
    }
}

private struct SettingsNavigationLocation: Equatable {
    let group: SettingsGroupConfiguration?
    let path: NavigationPath

    var isRoot: Bool { group == nil && path.isEmpty }
}

/// Retry a pending route when its resolution changes, without resetting
/// navigation for unrelated declaration or control updates.
private struct SettingsNavigationResolution: Equatable {
    let requestID: UUID?
    let pageIDs: [UUID]?
    let hasEntries: Bool
}
