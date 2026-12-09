# Migrating to Version 4

Upgrade from SettingsKit 3.1.0 to version 4, including presentation, search results, and automatic index updates.

## Why this is a major release

Version 4 makes SettingsKit a settings and search runtime with a single hosting entry point. Both styling systems and the implicit screen have been removed. Existing integrations using them must supply their own presentation.

The package product and import remain `SettingsKit`. Swift 6.2 and the minimum OS versions remain unchanged. Existing `.indexed(...)` overloads, `SettingsTagSet`/`Tags`, `.unindexed()`, `.settingsID(...)`, and `.settingsTags(...)` remain available. Your controls, bindings, persistence, and validation can stay in the app.

## Replace removed APIs

| Removed API | Migration |
| --- | --- |
| `SettingsView` | Use ``SettingsHost`` |
| Implicit `SettingsContainer.body` | Implement an explicit `body` |
| `SettingsStyle`, `AnySettingsStyle`, `.settingsStyle(...)` | Move container and group views into app-owned SwiftUI |
| `SettingsGroupStyle`, `AnySettingsGroupStyle`, `.settingsGroupStyle(...)` | Render rows and sections in your own views |
| `SettingsContainerConfiguration` | Read bindings and content from ``SettingsPresentationContext`` |
| `SidebarSettingsStyle`, `SingleColumnSettingsStyle`, `.sidebar`, `.single` | Supply `NavigationSplitView` or `NavigationStack` |
| `SettingsSearchPlacement` | Attach `.searchable(...)` where the app needs it |
| `SettingsRootTitleDisplayMode` | Apply SwiftUI toolbar/title modifiers directly |
| `CustomSettingsGroup` | Use ``SettingsPage`` with an ordinary SwiftUI view |
| `SettingsSearchResults`, `context.content`, `context.searchContent` | Draw rows from `context.searchResults` and display `context.rootContent` when not searching |
| `settingsIndexRevision` | Remove index-refresh counters; declare settings from SwiftUI state or observable data |
| `.settingsIntroduction()`, `.settingsIntroductionVisibility(...)`, `context.hasIntroduction(in:)` | Use app-owned headers, visibility tracking, and title behavior |

## Give the container a body

Keep your existing `settingsBody`, state, and bindings. In the container, replace the implicit body or `SettingsView` wrapper with:

```swift
var body: some View {
    SettingsHost(container: self) { context in
        NavigationStack(path: context.navigationPath) {
            Form {
                if context.isSearching {
                    ForEach(context.searchResults) { result in
                        Button(result.entry.searchTitle) {
                            context.open(result.destination)
                        }
                    }
                } else {
                    context.rootContent
                }
            }
            .navigationTitle(context.title)
            .searchable(text: context.searchText)
            .navigationDestination(for: SettingsGroupConfiguration.self) { group in
                Form { group.content }.navigationTitle(group.title)
            }
        }
    }
}
```

`SettingsHost` keeps its 3.1.0 initializer arguments, including `title`, `initialSearchText`, `navigationRequest`, and `onNavigationResult`. If you supplied navigation arguments to `SettingsView`, pass them to the host instead.

Remove both style modifiers. Move your style’s container and group rendering into ordinary SwiftUI views, using ``SettingsPresentationContext`` and ``SettingsGroupConfiguration`` where needed. The aliases `SettingsStyle.ContainerConfiguration`, `SettingsStyle.GroupConfiguration`, and `SettingsGroupStyle.Configuration` disappear with their protocols, along with the `makeContainer`, `makeGroup`, and `makeBody` entry points. Use the concrete context and group-configuration types in your app’s views.

`SettingsGroup` now renders value-based page links and inline sections. Inline titles appear as section headers and declared footers are displayed; remove any extra labels you added to supply those headings yourself. Your app supplies the navigation container, cards, root title treatment, and `.searchable(...)` placement.

Move reusable declarations into components whose bodies return `some SettingsContent`; they continue to contribute their indexed controls automatically. Your app chooses how to display those components. See the complete container in <doc:BuildingSettings>.

## Migrate search to navigation data

`SettingsSearchResults`, `context.searchContent`, and automatic `context.content` switching have been removed. Render your own navigation rows from `context.searchResults`, then call `context.open(result.destination)`. Keep controls on their normal settings screens.

Update result readers and renderers:

| Version 3 result | Version 4 replacement |
| --- | --- |
| `group` | `entry`, which can describe a page, section, setting, or action |
| `group.title` in a result label | `entry.searchTitle`, which includes any search-specific title override |
| `matchedItems` | `matches`; each match retains its entry, containing pages and sections, relevance score, and declaration order |
| `parentGroup` | `breadcrumbs`, the ordered containing pages and sections |
| `isNavigation` | Open `destination`; every result is a navigation result |
| `orderIndex` | `matches` contain individual `orderIndex` values; there is no result-level order field |
| Result `id` based on `group.id` | Result `id` follows `entry.id`, so individual control results have their own identities |

If one Account result represents several matching controls, `matches` still lists those controls. See <doc:IndexingAndSearch> for a worked example. A page-title match no longer expands into all of that page’s controls; children must match independently.

The body above opens the selected page. To also scroll to a matching control, handle `context.revealRequest` after that page is displayed, then call `context.completeReveal(request)`. The request identifies the page and row to scroll to. <doc:PresentingSettings> shows the `ScrollViewReader` integration. `indexedView(for:)` remains available for settings layouts, while search rows use destinations.

Use `SettingsPage` and `SettingsSection` for new declarations. `SettingsGroup` remains available for compatibility. Section titles are searchable by default. Use `.settingsSearchEntry(isResult: false)` to suppress only a section’s own result while retaining its context and searchable children. `.indexed(...)` and `.unindexed()` remain available. Add standalone search titles, synonyms, action kinds, and selection overrides with `.settingsSearchEntry(...)`.

`DefaultSettingsSearch` independently configures `scope`, `results`, and `selection`. Page-scoped search should receive the complete hierarchy plus `within: pageID`, preserving routes and ancestry. Custom searches still conform to `SettingsSearch`, returning the new result data.

### Update custom search implementations

The ``SettingsSearch`` method signature, ``AnySettingsSearch`` wrapper, `.settingsSearch(...)` modifier, and `.default` convenience remain available. Replace calls to the old `SettingsSearchResult(group:matchedItems:isNavigation:orderIndex:parentGroup:)` initializer with the new entry, breadcrumbs, destination, and matches.

For example, after your search has matched one entry, this helper constructs its result. `ancestors` contains the entry’s containing pages and sections, from root to nearest parent:

```swift
func makeResult(
    entry: SettingsNode,
    ancestors: [SettingsNode],
    score: Int,
    orderIndex: Int,
    selection: SettingsSearchSelection = .destination
) -> SettingsSearchResult {
    let match = SettingsSearchMatch(
        entry: entry,
        ancestors: ancestors,
        score: score,
        orderIndex: orderIndex
    )
    return SettingsSearchResult(
        entry: entry,
        breadcrumbs: ancestors,
        destination: match.destination(
            for: entry.searchMetadata.selection ?? selection
        ),
        matches: [match]
    )
}
```

Keep results in the order chosen by your search implementation. If you combine several matches into a page result, retain all those matches and use the represented page as `entry`. Pass the full hierarchy when searching within a page so destinations include the complete route.

Skip nodes and their children when `isIncludedInSearch` is false. Use `isSearchable` to decide whether an included node may produce its own result; sections are now eligible too. Read `searchTitle` for the search label and include `searchMetadata.terms` alongside tags when your matching algorithm supports the new authored terms.

## Update custom node construction

`SettingsNode.group` now has a trailing defaulted `search` value after `searchable`; `SettingsNode.item` has one too. Existing constructor calls can omit it. Add the associated value to exhaustive patterns: group cases now have eight values, and item cases have five.

Node `title` remains the declared title; `searchTitle` applies an optional search-specific override. `systemImage` can now include an entry’s search symbol. Use `kind` to distinguish pages, sections, settings, and actions. `isSearchable` now allows section results; `isIncludedInSearch` still controls exclusion of a whole subtree.

The ``SettingsContent`` node-building methods keep their signatures. Forward the supplied ``SettingsContentScope`` when delegating to other settings content, and resolve a host’s groups through `context.groupConfiguration(for:)`. See <doc:AddingAppViews> for an adapter that creates search nodes directly from field descriptions.

## Remove revision-driven index refreshes

Remove your `settingsIndexRevision` implementation and any counters maintained solely to refresh the index. That property is no longer part of ``SettingsContainer`` or read by the host. Keeping an old implementation would leave an ordinary property that has no refresh effect.

Declare conditional pages, titles, terms, and exclusions from SwiftUI state or observable model data. The host tracks changes to those declarations automatically, including observable reads in custom `makeNodes(in:)` implementations. For example, changing the model value used as a page title updates its search entry without incrementing a revision.

Search text and navigation use the current index rather than rebuilding it. See <doc:IndexUpdates> for which declaration branches update and when supplying a changed container triggers a complete rebuild.

## Deferred content builders

`SettingsGroup`, `SettingsPage`, and `SettingsSection` retain their content builders and evaluate them in the relevant indexing or SwiftUI rendering scope. Your existing trailing-closure declarations keep the same syntax. A helper that forwards a content closure to these initializers must mark that parameter `@escaping`:

```swift
struct AccountPage<Content: SettingsContent>: View {
    private let page: SettingsPage<Content>

    init(@SettingsContentBuilder content: @escaping () -> Content) {
        page = SettingsPage("Account", content: content)
    }

    var body: some View { page }
}
```

Keep builders free of side effects: indexing and rendering can each evaluate them. See <doc:IndexUpdates> for branch granularity and root rebuilds.

## Use ordinary pages for arbitrary destinations

`CustomSettingsGroup` has been removed. Use ``SettingsPage`` with your SwiftUI view as its content, and replace the initializer's `tags:` argument with `.settingsTags(...)`:

```swift
SettingsPage("Storage") {
    StorageDashboard()
}
.settingsTags(["disk", "cache"])
```

Ordinary SwiftUI views are already unindexed; the page remains searchable by title and tags. See <doc:AddingAppViews> for more on arbitrary destinations.

## Own navigation and titles

``SettingsNavigationRequest`` keeps its title-based route and callback API. As in 3.1.0, the first page goes into `context.selectedGroup`, and any remaining pages go into `context.navigationPath`. Your app-owned split view must display both. In a single stack, title-based requests also need your interface to display the first selected page.

For search results, the new `context.open(destination, style:)` handles this choice: `.stack` places the entire page route in the path; `.split` selects its first page and places the remainder in the nested path. Opening a result clears the query. It returns `false` without changing navigation if the route or requested row has disappeared.

Remove `.settingsIntroduction()`, `.settingsIntroductionVisibility(...)`, and `context.hasIntroduction(in:)`. Compose an ordinary SwiftUI header into your settings and keep visibility tracking and navigation-title behavior in your app. The demo’s `DemoSettingsIntroduction` and `SettingsIntroductionTitle` show a complete example using SwiftUI preferences and scroll visibility on iOS 18 and later. See <doc:PresentingSettings>.

## Upgrading from version 2

First review the [version 3 migration guide](https://github.com/Aeastr/SettingsKit/blob/3.1.0/Sources/SettingsKit/SettingsKit.docc/Essentials/MigratingToVersion3.md) for icon, metadata, and scoped indexing changes, then apply this guide.
