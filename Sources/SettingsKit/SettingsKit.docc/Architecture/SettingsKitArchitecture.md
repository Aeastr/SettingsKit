# SettingsKit Architecture

Follow a setting from its declaration to search and navigation. The examples use one settings screen throughout, with an Account page and an optional Backups page.

## What the host reads from your settings

`settingsBody` declares the settings. The normal SwiftUI `body` creates a ``SettingsHost`` and decides how to display them. Here, the screen receives an observable preferences model from its app:

```swift
import Observation
import SettingsKit
import SwiftUI

@Observable
final class SettingsPreferences {
    var syncEnabled = true
    var showsBackupOptions = true
    var accountSearchTitle = "Account Status"
}

struct AppSettings: SettingsContainer {
    @Bindable var preferences: SettingsPreferences

    var settingsBody: some SettingsContent {
        SettingsPage("Account") {
            Toggle("Sync", isOn: $preferences.syncEnabled)
                .indexed("Sync", tags: ["cloud"])
        }

        if preferences.showsBackupOptions {
            SettingsPage("Backups") {
                Text("Backup options")
            }
        }
    }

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
                .navigationDestination(for: SettingsGroupConfiguration.self) { page in
                    Form { page.content }
                        .navigationTitle(page.title)
                }
            }
        }
    }
}
```

`SettingsHost(container: self)` reads this container’s `settingsBody`. It provides the declared views through `context.rootContent` and builds a search index from the same declarations.

The Sync toggle edits `preferences.syncEnabled`. Its search entry records the title “Sync,” the term “cloud,” and its location inside Account. Searching uses that description; opening the result displays the page with the original toggle.

### What a node contains

The host creates ``SettingsNode`` values for pages, sections, and indexed controls. Inside the host’s content closure, you can inspect the Account page and its Sync entry:

```swift
let accountNode: SettingsNode? = context.nodes.first {
    $0.title == "Account"
}
let syncNode: SettingsNode? = accountNode?.children?.first {
    $0.title == "Sync"
}

// accountNode?.kind is .page
// syncNode?.kind is .setting
// syncNode?.tags is ["cloud"]
```

A node describes an entry; it does not contain the toggle or its bound value. The host separately keeps track of how to display each page’s content. Search can therefore find Sync without displaying Account or running any actions on that page.

## What happens when a page opens

In the screen above, ordinary page links and selected search results both lead to ``SettingsGroupConfiguration`` values. This closure tells SwiftUI how to display one:

```swift
.navigationDestination(for: SettingsGroupConfiguration.self) { page in
    Form { page.content }
        .navigationTitle(page.title)
}
```

The configuration contains the page’s title, identifier, and content to display. Its `content` waits to look up the page’s views until SwiftUI adds the destination to the view hierarchy. SwiftUI can then track the model values read by the page’s controls as part of that page.

For example, a sidebar can keep the Account link visible while Backups is open. Preparing that link and displaying Account are separate steps. SettingsKit looks up Account’s content in the second step, for sidebar and stack navigation on every platform.

If you draw the navigation rows yourself, get their configurations from the host. The following replaces `context.rootContent` inside the example’s root form; the existing `navigationDestination` closure still displays each selected page:

```swift
ForEach(context.nodes.filter { $0.kind == .page }) { node in
    if let page = context.groupConfiguration(for: node) {
        NavigationLink(value: page) {
            page.label
        }
    }
}
```

Each host keeps its own page content. Ask the host displaying the rows for its configurations, rather than sharing a configuration between windows. See <doc:PresentingSettings> for more navigation examples.

## How the index stays current

The example reads `preferences.showsBackupOptions` to decide whether Backups belongs in `settingsBody`. SettingsKit tracks that read through Swift Observation. When the value changes, it reevaluates the affected declaration branch and publishes the updated metadata for SwiftUI presentation and search.

For example, add this toggle before the Account page in `settingsBody`:

```swift
SettingsSection("Features") {
    Toggle("Show Backup Options", isOn: $preferences.showsBackupOptions)
}
```

Turning it off removes the Backups link and its search entry. Turning it on adds both again. The same process applies when a declaration reads a value to choose a title, search terms, or search exclusions.

Controls also update through their bindings. A value read only by a displayed control updates that control; a value read while constructing the declarations also updates the host. Open pages look up content through the host’s current registrations, so their content follows declaration changes too.

For the observation boundaries, cached work, and cost of updates, see <doc:IndexUpdates>.

## Sharing values between screens

The `AppSettings` screen receives its model rather than creating one. Here is an app that gives two windows the same preferences:

```swift
@main
struct ExampleApp: App {
    @State private var preferences = SettingsPreferences()

    var body: some Scene {
        WindowGroup("Main Settings") {
            AppSettings(preferences: preferences)
        }
        WindowGroup("Other Settings") {
            AppSettings(preferences: preferences)
        }
    }
}
```

Each `AppSettings` creates a host with its own search text and navigation. One window can show Account while another shows search results. Both screens edit the same `preferences.syncEnabled`, so changing Sync in one updates the value displayed in the other.

## How settings are identified

SettingsKit uses node identifiers to connect search entries to their controls and pages. An identifier includes where the declaration sits in the hierarchy. Two different pages can each contain a “Sync” setting without referring to the same control.

When two declarations with the same name sit beside each other, give them distinct identities. For example, these two pages could appear together inside `settingsBody`:

```swift
SettingsPage("Account") {
    Text("Personal account")
}
.settingsID("personal-account")

SettingsPage("Account") {
    Text("Work account")
}
.settingsID("work-account")
```

Use `.settingsID(...)` for pages and sections. For repeated controls, use the `id` argument of `.indexed(..., tags:, id:)`. Declarations repeated inside `ForEach` need these settings identities too.

Generated node identifiers are deterministic across processes for the same declaration and parent scope, allowing metadata to be exported in a bundled ``SettingsSearchIndex``. Moving a declaration under a different parent changes its identifier; changing an implicit identity input such as its title can also change it. Save your own model identifiers for bookmarks or app routes, then find the corresponding settings in the current hierarchy.
