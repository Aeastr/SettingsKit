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

## Keep the index current

Search must be able to distinguish repeated declarations. If two pages beside each other are both named Account, give each a different `.settingsID(...)`. For repeated controls, use the `id` argument of `.indexed(..., tags:, id:)`. See <doc:SettingsKitArchitecture> for an example and why these identifiers belong to the current hierarchy.

The index follows your settings declaration automatically. Renaming entries, changing terms, adding or removing conditional settings, and changing search exclusions update search through SwiftUI’s normal state and observation updates. Declare only features available on the current platform. A temporarily disabled setting can remain searchable when its normal page explains how to enable it.

The host tracks observable reads separately for built-in declaration branches. A change inside a page’s content builder or a `ForEach` element reevaluates that branch, updates its registrations, and recombines the metadata path to the root. Unchanged siblings retain their cached declarations. A root declaration change or an updated container can still rebuild the complete tree.

A separate runtime view owns search and navigation state, so typing a query, opening a result, and completing a reveal reuse the current snapshot. Values read only by displayed controls update those controls through SwiftUI.

A custom `makeNodes(in:)` hook remains a single tracked contribution, including its nested traversal. Keep declarations and node-building methods inexpensive; load data and perform actions in your model or displayed controls. See <doc:IndexUpdates> for observation boundaries, batching, initial indexing overhead, and incremental-update costs.

See <doc:PresentingSettings> for opening routes and handling reveal requests.
