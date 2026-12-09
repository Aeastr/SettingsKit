# Indexing and Search

Help people find settings using the words they know. SettingsKit describes each match and how to reach it. Your app displays the search field and results, opens the selected page, and scrolls to the matching control when needed.

## Define meaningful entries

Pages and sections can be found by their titles by default. A section's layout role does not prevent someone searching for its visible heading. For example, searching “Colors” finds the Colors section on Appearance and can open that page and scroll to the section. Its child controls appear only if they independently match the query.

Use `results: .pages` to collect section and control matches under their containing page, or `scope: .pages` to search only page titles and their terms. These choices are independent of how sections are displayed.

``SettingsGroup`` remains available for compatibility. Choosing whether a group opens a page or displays inline does not choose how search returns its matches.

Inside `settingsBody`, give individual controls search titles and terms. These fragments use bindings and action state supplied by the app:

```swift
Toggle("Dark Mode", isOn: $darkMode)
    .indexed("Dark Mode", tags: ["night", "appearance"])

Button("Add") { showingWorkflowEditor = true }
    .indexed("Add Workflow")
    .settingsSearchEntry(terms: ["new automation"], kind: .action)
```

Searching for “new automation” can find Add Workflow. Selecting that result opens the page and requests scrolling to the Add button. The person can then press the button to start the action.

Use ``SettingsTagSet`` and ``Tags`` to share keywords. SwiftUI views without indexing still render normally.

## Separate search labels from visible labels

A row labelled “Add” makes sense on a Calendar page, but needs more context in search. Inside that page, declare the chooser like this, where `CalendarProviderChoices` is your app’s view:

```swift
SettingsPage("Add", systemImage: "plus") {
    CalendarProviderChoices()
}
.settingsSearchEntry(
    title: "Add Calendars",
    terms: ["add calendar", "connect calendar"]
)
```

The row can say “Add” in context while its search result says “Add Calendars.” An alternate phrase such as “call screening” can find “Screen Unknown Callers.” Picker choices can contribute terms to the picker without becoming separate entries.

Use `.settingsSearchEntry(isResult: false)` when a section should provide context without its own result. Its indexed children remain searchable. This is an explicit app choice; section titles are searchable without extra modifiers.

## Choose what to search and what to show

There are three separate choices:

- `scope` chooses which entries may match: pages only, or all searchable entries. A page can match its title or its search terms.
- `results` chooses whether to show each match separately or collect matches under one row per page.
- `selection` chooses where opening a result takes the person. The next section explains those options.

For example, a query matching three controls on Account can produce three control rows or one Account row. That choice does not change which controls matched.

```swift
// Page names and their authored terms, at any depth.
DefaultSettingsSearch(scope: .pages)

// Match settings inside pages, but return each page once.
DefaultSettingsSearch(scope: .all, results: .pages)

// Return specific matching pages, sections, settings, and actions.
DefaultSettingsSearch(scope: .all, results: .matches)
```

Apply `.settingsSearch(...)` outside the host so it receives your configuration. Using the container from <doc:GettingStarted>, this searches all entries but shows one row per matching page:

```swift
AppSettings()
    .settingsSearch(DefaultSettingsSearch(scope: .all, results: .pages))
```

Without a configuration, the default searches all entries, shows individual matches, and uses `.destination` selection.

Matching ignores differences in case, accents, and punctuation. It can find a complete title or search term, the start of one, or text within one. More specific matches rank higher; equally ranked matches keep their declaration order.

Words from containing pages and sections can help explain a query. For example, “calendar Google” can find an entry titled Google inside Calendar. At least one query word must match the entry itself: searching only for Calendar does not return every control on that page.

Add alternate wording yourself through tags or `terms`; for example, add “call screening” to Screen Unknown Callers. For a different matching algorithm, supply your own ``SettingsSearch`` implementation.

## Choose where selection lands

After choosing which results to show, choose what selecting one should do. ``SettingsSearchSelection`` provides these options; “reveal” means opening the containing page and asking the app to scroll to the entry:

| Policy | Page entry | Setting, section, or action |
| --- | --- | --- |
| `.destination` | Open its destination | Open its containing page and reveal the entry |
| `.containingPage` | Open the page containing its navigation row | Open its containing page at the top |
| `.reveal` | Reveal its navigation row in the containing page | Reveal the entry in its containing page |

For “Add Calendars,” `.destination` opens the provider chooser and `.reveal` opens Calendar and scrolls to Add. Configure the default on ``DefaultSettingsSearch`` or override an entry with `.settingsSearchEntry(selection: .reveal)`.

When results are grouped by page, selecting Account normally opens Account. If you choose `.reveal`, the result instead targets the highest-ranked matching control or row on that page. Each ``SettingsSearchMatch`` also has `destination(for:)` if you want to choose where a particular row opens when it is selected.

## Read complete result context

Suppose Sync and Back Up both match a query on the Account page, and you show one result per page. The resulting ``SettingsSearchResult`` gives you:

- `entry`: Account, the page represented by the row.
- `breadcrumbs`: the pages and sections containing Account, for optional labels above or below the title.
- `destination`: the pages to open and, when requested, a row to scroll to.
- `matches`: Sync and Back Up, each with its location, relevance score, and declaration order.

Grouping results therefore keeps the information needed to explain why Account matched. Controls declared directly on the settings root can be grouped into a row named “Settings”; set `rootTitle` to change that label.

The app can name the setting or page, show only page ancestors, include a useful section, or omit breadcrumbs. Read `entry.systemImage` for an optional symbol; provide one for individual settings or actions with `.settingsSearchEntry(systemImage: ...)`. An empty destination route addresses the settings root. No search result embeds a live SwiftUI control.

To search only inside an open page, pass all of `context.nodes` and use `within` to choose that page. This fragment belongs in a destination view where `page` is its configuration and `pageQuery` is the app’s search text:

```swift
DefaultSettingsSearch().search(
    nodes: context.nodes,
    query: pageQuery,
    within: page.id
)
```

Only entries inside that page can match. Passing the full index still lets search work out how to reach them from the settings root and which page names to show above each result.

## Exclude content

Apply `.unindexed()` to keep content visible in settings but remove it from search. Applying it to a page also excludes every setting inside that page, including controls with their own `.indexed(...)` modifiers.

Use `.settingsSearchEntry(isResult: false)` when you only want to hide a page or section’s own result. Its child settings can still be found.

If you implement ``SettingsSearch``, check `isIncludedInSearch` before visiting a node or its children. Then check `isSearchable` to decide whether that node can have its own result. An entry explicitly marked `isResult: false` can still provide context for its children without producing its own result.

## Keep changing lists outside the index

Index the setting or task people are looking for, such as “Printer Settings” or “Add Printer.” Discovered printers are live choices inside that page. Keep their list in an ordinary SwiftUI child view whose `body` reads the changing data:

```swift
struct AvailablePrintersView: View {
    let model: PrinterModel // An app-owned @Observable model and discovery service.

    var body: some View {
        ForEach(model.printers) { printer in
            Button(printer.name) { model.select(printer) }
        }
    }
}

// Inside settingsBody, with the app's selection state:
SettingsPage("Printer Settings", systemImage: "printer") {
    Button("Add Printer") { showingPrinterPicker = true }
        .indexed("Add Printer")
    AvailablePrintersView(model: model)
}
```

`AvailablePrintersView` contributes no nodes. Printers appearing, disappearing, or changing names update that view without refreshing the index. Read `model.printers` inside the child view's `body`; constructing a `ForEach(model.printers)` directly in the settings declaration would make the list an indexing dependency, even if its rows have no `.indexed(...)` modifier. SettingsKit supplies the indexing boundary; the app supplies printer discovery and selection.

Other app examples follow the same pattern:

- A fitness app indexes “Connect Heart Rate Monitor” while nearby sensors update only the discovery list. Apps can discover compatible Bluetooth Low Energy peripherals through Core Bluetooth with Bluetooth permission.
- A smart-home app indexes “Add Accessory” while accessories discovered through its supported setup flow appear and disappear.
- An audio app indexes “Audio Output” while available routes and connection status update in its route picker.
- A download app indexes “Manage Downloads” while progress and transfer status update in the displayed view.

Wi-Fi settings are a system-level analogy: index the Wi-Fi page and enable switch, while nearby networks update only the list. For app documentation and interfaces, use the discovery capabilities available to that app rather than assuming access to the system's complete Wi-Fi or Bluetooth device lists.

If the app intentionally offers search for individual saved printers, accessories, or accounts, index those entries with stable model identifiers and allow their changes to update the index.

`.unindexed()` controls search inclusion. It still builds semantic nodes and registrations needed by normal navigation, so a changing settings subtree marked `.unindexed()` can still trigger index work. Use an ordinary child `View` for display-only data that should contribute no indexing dependencies.

## Precompute and bundle search metadata

``SettingsSearchIndex`` exports a versioned JSON snapshot containing titles, terms, hierarchy, exclusions, and route identifiers. Generate it from the app's declaration in a development tool or test, then include the file in the app target's bundle resources:

```swift
// Run ahead of shipping, on the main actor, with the intended configuration.
let index = SettingsSearchIndex(content: AppSettings().settingsBody)
try index.write(to: outputURL)

// Load once in the app's model or startup code.
let url = Bundle.main.url(forResource: "SettingsIndex", withExtension: "json")!
let bundledIndex = try SettingsSearchIndex(contentsOf: url)
let results = bundledIndex.search(query: "wireless")
```

This lets an app search metadata before constructing or presenting its live settings hierarchy. The app owns loading and error handling; it can regenerate metadata from its declaration if loading fails. Search options remain available through `search(query:using:)`, for example `using: DefaultSettingsSearch(results: .pages)`.

A bundled snapshot is fixed. Generate separate resources for the platform, language, and feature configuration being shipped, and regenerate them when declarations or terms change. Use live indexing for settings whose availability or search metadata depends on current app or account state. Keep dynamic display-only lists out of both forms of the index.

Generated identifiers are deterministic across processes. Use `.settingsID(...)` for pages and sections and `indexed(..., tags: ..., id: ...)` for items whose identity must survive title changes; identical siblings need distinct identifiers. Custom node-building hooks must also supply repeatable IDs.

A snapshot stores metadata rather than SwiftUI views, bindings, actions, or footers. An app can display its search results immediately and open their destinations through a matching live `SettingsHost` context when settings are mounted. The host still builds its live navigation registrations and maintains its own index; loading a snapshot does not replace that work. Using the snapshot for search avoids declaration traversal for that search, rather than precompiling the settings UI.

## Keep the index current

Search must be able to distinguish repeated declarations. If two pages beside each other are both named Account, give each a different `.settingsID(...)`. For repeated controls, use the `id` argument of `.indexed(..., tags:, id:)`. See <doc:SettingsKitArchitecture> for an example and why these identifiers belong to the current hierarchy.

The index follows your settings declaration automatically. Renaming entries, changing terms, adding or removing conditional settings, and changing search exclusions update search through SwiftUI’s normal state and observation updates. Declare only features available on the current platform. A temporarily disabled setting can remain searchable when its normal page explains how to enable it.

The host tracks observable reads separately for built-in declaration branches. A change inside a page’s content builder or a `ForEach` element reevaluates that branch, updates its registrations, and recombines the metadata path to the root. Unchanged siblings retain their cached declarations. A root declaration change or an updated container can still rebuild the complete tree.

A separate runtime view owns search and navigation state, so typing a query, opening a result, and completing a reveal reuse the current snapshot. Values read only by displayed controls update those controls through SwiftUI.

A custom `makeNodes(in:)` hook remains a single tracked contribution, including its nested traversal. Keep declarations and node-building methods inexpensive; load data and perform actions in your model or displayed controls. See <doc:IndexUpdates> for observation boundaries, batching, initial indexing overhead, and incremental-update costs.

See <doc:PresentingSettings> for opening routes and handling reveal requests.


## Recent pages on macOS and iOS

On macOS and iOS, `SettingsPresentationContext.recentPages` provides up to eight visited pages, newest first. Successful `open` calls and navigation requests record their final page. Mounted page content also records visits from native navigation links and Back/Forward. Revisiting a page moves it to the front. The list belongs to the host's current session and uses current metadata and complete page routes; removed pages and pages excluded from search are omitted.

The macOS demo displays these pages in the native search suggestion popover. Add `.searchSuggestions` after `.searchable`, and render a “Recents” section only while the query is empty. SwiftUI presents suggestions when the search field has focus. Use `context.open(result.destination, style: .split)` for sidebar navigation, then dismiss search with the `dismissSearch` environment action. Typing hides Recents and leaves the app's normal search results visible.

On iOS, the demo reads SwiftUI’s `isSearching` environment value inside the searchable content. An empty, focused search field replaces the form content with Recents; typing replaces those rows with search results, and cancelling restores the settings content. Recent pages use standard category row icons and spacing on each platform.
