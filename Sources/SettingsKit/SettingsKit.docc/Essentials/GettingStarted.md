# Getting Started

Declare your settings and present them inside app-owned navigation.

## Requirements

Use Swift 6.2 or later with iOS 17, macOS 14, tvOS 17, watchOS 10, or visionOS 1 and later. Add the `SettingsKit` package product to your app target.

## Create a settings screen

```swift
import SettingsKit
import SwiftUI

struct AppSettings: SettingsContainer {
    @State private var notificationsEnabled = true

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
                    Form { group.content }
                        .navigationTitle(group.title)
                }
            }
        }
    }

    var settingsBody: some SettingsContent {
        SettingsPage("General") {
            Toggle("Notifications", isOn: $notificationsEnabled)
                .indexed("Notifications", tags: ["alerts"])
        }
    }
}
```

Present `AppSettings()` from your app. Its `settingsBody` declares a General page containing the Notifications toggle. Its SwiftUI `body` creates the host and displays its content in a form. `SettingsHost(container: self)` reads the same container’s `settingsBody` to build the search index and provide `context.rootContent`.

Searching for “General” finds the page by its title. Searching for “Notifications” or “alerts” finds the toggle because of `.indexed(...)`. The `if context.isSearching` branch draws buttons for those results. Selecting Notifications opens General; it also asks the app to scroll to the toggle. This starter example opens the page; <doc:PresentingSettings> adds the scrolling behavior.

SettingsKit supplies the page and section declarations, search index, and navigation data. Your app chooses its navigation containers, result rows, layout, and scrolling.

The example stores a value in view state. For values that survive the view’s lifetime, use your app’s observable model, bindings, or persistent storage. The app owns validation and actions too.

## Continue

See <doc:BuildingSettings> for composition, <doc:IndexingAndSearch> for matching and exclusions, and <doc:PresentingSettings> for navigation and presentation. Existing integrations should start with <doc:MigratingToVersion4>.
