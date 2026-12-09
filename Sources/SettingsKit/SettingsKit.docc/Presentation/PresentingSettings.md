# Presenting Settings

Your app draws the settings screen and its search results. SettingsKit supplies the declared content, finds matching entries, and identifies the pages and controls to open. This guide connects those results to navigation and scrolling.

## Choose the screen layout

Place `context.rootContent` in your app’s form or other layout to display the declared settings. It includes ordinary views such as headers and version labels as well as indexed controls. Use each destination configuration’s `content` to display its complete page too.

`context.nodes` describes pages, sections, and indexed entries. It omits display-only views, so rebuilding a destination from those nodes alone would lose content such as an unindexed version label. Use nodes to draw navigation labels, then display the selected page’s content. <doc:SettingsKitArchitecture> shows that lookup in context.

Apply SwiftUI modifiers such as `tint`, `controlSize`, and `toggleStyle` where your app needs them. For adding your own views inside a page, see <doc:AddingAppViews>.

## Render search rows

Replace the `body` of `AppSettings` from <doc:GettingStarted> with this version to add page names beneath each search result:

```swift
var body: some View {
    SettingsHost(container: self) { context in
        NavigationStack(path: context.navigationPath) {
            Form {
                if context.isSearching {
                    ForEach(context.searchResults) { result in
                        Button {
                            context.open(result.destination)
                        } label: {
                            VStack(alignment: .leading) {
                                Text(result.entry.searchTitle)
                                Text(result.breadcrumbs
                                    .filter { $0.kind == .page }
                                    .map(\.title)
                                    .joined(separator: " › "))
                                    .font(.caption)
                            }
                        }
                    }
                } else {
                    context.rootContent
                }
            }
            .searchable(text: context.searchText)
            .navigationDestination(for: SettingsGroupConfiguration.self) { page in
                Form { page.content }.navigationTitle(page.title)
            }
        }
    }
}
```

The query decides which branch of the form is visible: the declared settings or your result buttons. Add your own empty state and row appearance. Each button opens the normal page containing the match. For the meaning of `entry`, `breadcrumbs`, and `matches`, see <doc:IndexingAndSearch>.

## Open a search destination

`context.open(result.destination)` opens the pages needed to reach the result and clears the search query. For a result inside General → Keyboard, stack navigation opens General and then Keyboard.

Before navigating, the host checks that those pages and any requested control still exist. If the app has removed one since the search ran, `open` returns `false` and leaves navigation unchanged. If a control should be scrolled into view, the host also sets `context.revealRequest`; the scrolling example below handles that request.

For a split view, use `context.open(result.destination, style: .split)`. In the same example, General becomes `context.selectedGroup`, which your app displays in the detail column. Keyboard goes into `context.navigationPath`, which opens it within that column. The demo shows both stack and split arrangements.

A destination’s `pageIDs` list the pages to open in order—for example, General followed by Keyboard. Its optional `revealID` identifies the control or row to scroll to on the last page. An empty page list means the settings root. If your app already has a router, it can read these identifiers and perform the navigation itself.

## Open a page programmatically

Search results already contain a ``SettingsDestination`` that you can open as shown above. An app route may instead identify pages by title; use ``SettingsNavigationRequest`` for that case.

Pass a fresh request to the host’s `navigationRequest` parameter. Supply the unique, localized page titles from the first destination to the requested page; inline sections are traversed automatically. For the About → Licenses hierarchy in <doc:BuildingSettings>, create:

```swift
SettingsNavigationRequest(groupTitles: ["About", "Licenses"])
```

For this request, the host puts About in `context.selectedGroup` and Licenses in `context.navigationPath`. A sidebar interface displays About in its detail column and uses the path to open Licenses within that column.

If you use this title-based request with a single navigation stack, your interface must also display the first selected page. Binding only the stack’s path would miss About. When opening a search result in a stack, use `context.open(result.destination)` instead; it places both About and Licenses in the path.

Use the host's `onNavigationResult` callback to consume the request and handle missing or ambiguous titles. Keep URL parsing and tab selection in your app router. A fresh request has a new identity so the same route can be requested again.

## Add navigation controls

``SettingsHost`` keeps Back and Forward history for each presentation. Add `.settingsNavigationControls()` to the root screen and each destination to use the standard controls:

```swift
Form { context.rootContent }
    .settingsNavigationControls()
    .navigationDestination(for: SettingsGroupConfiguration.self) { page in
        Form { page.content }
            .navigationTitle(page.title)
            .settingsNavigationControls()
    }
```

Place this inside the host’s content closure and your navigation container. On macOS, Back and Forward replace the native stack Back button and remain visible but disabled when unavailable. On iOS, native Back and swipe navigation remain. To add Forward at the top leading edge, use `.settingsNavigationControls(showsForward: true)` on the root screen and each destination. On iOS, Forward is hidden when unavailable, with visibility state updated inside `withAnimation`, respecting Reduce Motion.

A visit includes the selected category or tab and its nested navigation path. Native Back and swipe navigation preserve Forward history. Opening a new destination after going back replaces the forward branch. The initial category in a split presentation replaces the empty detail state. Restoring a visit clears the search query and pending reveal command.

The host updates Forward availability when the navigation binding changes. All destinations share that visibility state, so a returning page does not need to appear before its toolbar can update.

For custom buttons or other platforms, use ``SettingsPresentationContext/canGoBack``, ``SettingsPresentationContext/canGoForward``, ``SettingsPresentationContext/goBack()``, and ``SettingsPresentationContext/goForward()``. History is managed by the host even when the toolbar modifier is omitted; navigation containers and control placement remain app-owned.

## Keep sidebar selection and detail state aligned

In a `NavigationSplitView`, bind the sidebar's selection to `context.selectedGroup` and use `context.navigationPath` for the detail's nested stack. Clear the nested path when the user selects a different sidebar page. Render the selected configuration's `content` inside the detail hierarchy.

The [demo sidebar](https://github.com/Aeastr/SettingsKit/blob/main/demo/SettingsKitDemo/Sources/Settings/AppSettingsDemo.swift) shows this wiring. It gives the detail content `.id(group.id)` so changing the selected page starts a new detail view lifetime. That also resets local detail state; keep values that should survive page changes in the app's model.

If a revisited control displays an old value, compare it with the model after changing a value, opening another page, and returning. Repeat through search and any other window or tab that shares the model. If the model has the new value but the control shows the old one, check that the detail reads the same model instance and that its `.id(...)` changes when a different sidebar page is selected. See <doc:SettingsKitArchitecture> for why page content is looked up when the page opens.

## Use tabs for a macOS preferences window

The demo’s macOS Settings window shows the same pages in a native `TabView`, with icons and labels across the top. Its main window keeps the sidebar presentation. Both use the same settings model and declarations.

[AppSettingsTabs](https://github.com/Aeastr/SettingsKit/blob/main/demo/SettingsKitDemo/Sources/Settings/AppSettingsTabs.swift) uses `context.selectedGroup` to select the root tab and `context.navigationPath` for pages opened within it. Selecting a tab opens its root page with `.split` route handling; any nested pages use that tab’s navigation stack. The tabbed presentation omits search.

## Scroll to the matched setting

Opening a page does not ensure that a matching toggle is visible; it might be below the fold. A reveal request tells the app which page contains the match and which row to scroll to. Indexed controls, pages, and sections already attach the SwiftUI identifiers needed for scrolling.

Inside your `navigationDestination` closure, where `page` is the selected configuration, wrap its form in a `ScrollViewReader`:

```swift
ScrollViewReader { proxy in
    Form { page.content }
        .task(id: context.revealRequest?.id) {
            guard let request = context.revealRequest,
                  request.pageID == page.id else { return }
            await Task.yield()
            guard !Task.isCancelled else { return }
            proxy.scrollTo(request.targetID, anchor: .center)
            context.completeReveal(request)
        }
}
```

The task checks that this is the requested page, gives SwiftUI an opportunity to lay out its content, then scrolls to the target. `completeReveal(request)` tells the host that this request has been handled. The host keeps the request available while navigation opens the page.

For controls on the settings root, check `request.pageID == nil` instead. Selecting the same setting again creates a new request so the task can run again. If your target is inside collapsed or asynchronously loaded content, expand or load it before scrolling and completing the request.

The demo’s `DemoSettingsReveal` wraps this pattern. When drawing a group’s children yourself, use `scopedContent` so their view identifiers match the target identifiers in scroll requests; see <doc:AddingAppViews>.

## Coordinate page content with the navigation title

The demo uses an introductory header and a navigation title that appears when the introductory header scrolls out of view. All of that behavior lives in the demo:

- `DemoSettingsIntroduction.swift` defines the custom header and observes its scroll visibility on iOS 18 and later. A SwiftUI preference reports visibility to the containing page.
- `DemoSettingsDestination` in `DemoSettingsPresentation.swift` reads that preference and owns title visibility state. It consumes the preference at the page boundary so nested destinations keep independent titles. Pages without a header show their normal title, and search results always show the title.
- `SettingsIntroductionTitle.swift` presents and animates the title, preserves the semantic navigation title, and respects Reduce Motion.

Other platforms retain normal title presentation. Adding or removing a header updates SwiftUI presentation directly.

Use the same approach for your own banners, status views, previews, and page-specific interactions: compose the view into settings, then let your app coordinate its behavior through state, preferences, or environment values.
