# Building Settings

Arrange settings into pages and sections, and extract reusable components. Start with <doc:GettingStarted> if you have not yet added a host to your app.

## Combine pages, sections, and components

Use ``SettingsPage`` when selecting a row should open another screen. Use ``SettingsSection`` to group controls on the current screen. A page can contain more pages, creating nested navigation.

Omit the title to create a section without a header, for example in a root settings list or sidebar:

```swift
SettingsSection {
    SettingsPage("Profile") { ProfileSettings() }
    SettingsPage("Sync") { SyncSettings() }
}
SettingsSection(footer: "Changes apply to this device.") {
    SettingsPage("Appearance") { AppearanceSettings() }
}
```

Untitled sections keep their grouping, footers, and searchable children. Each declaration has its own identity. When generating multiple sections from the same declaration in a loop, use `.settingsID(...)` with a stable model identifier. App-owned layouts that render node metadata should omit the header when `node.title.isEmpty`.

This complete screen puts a reusable Account section between a Notifications section and an About page:

```swift
import SettingsKit
import SwiftUI

struct AppSettings: SettingsContainer {
    @State private var notificationsEnabled = true
    @State private var syncEnabled = true

    var settingsBody: some SettingsContent {
        SettingsSection("Notifications") {
            Toggle("Allow Notifications", isOn: $notificationsEnabled)
                .indexed("Allow Notifications")
        }

        AccountSettings(syncEnabled: $syncEnabled)

        SettingsPage("About") {
            Text("Version 1.0")
            SettingsPage("Licenses") {
                Text("Open-source acknowledgments")
            }
        }
    }

    var body: some View {
        SettingsHost(container: self) { context in
            NavigationStack(path: context.navigationPath) {
                Form {
                    context.rootContent
                }
                .navigationTitle(context.title)
                .navigationDestination(for: SettingsGroupConfiguration.self) { page in
                    Form { page.content }
                        .navigationTitle(page.title)
                }
            }
        }
    }
}

struct AccountSettings: SettingsContent {
    @Binding var syncEnabled: Bool

    var body: some SettingsContent {
        SettingsSection("Account") {
            Toggle("Sync", isOn: $syncEnabled)
                .indexed("Sync", tags: ["account", "cloud"])
        }
    }
}
```

Present `AppSettings()` in your app. The root form shows Notifications, Account, and a link to About. About contains a link to Licenses. The host reads `settingsBody` to index and display these declarations. `AccountSettings` contributes its section in place, just as if you had written that section between Notifications and About.

The container owns both values. `$syncEnabled` passes a binding to the extracted component so its toggle can update the same state.

## Return settings content from reusable components

`AccountSettings.body` returns `some SettingsContent`, so the host includes its section and indexed toggle automatically. The binding lets that toggle edit the value owned by `AppSettings`.

If a component contributes several top-level pages or sections, add `@SettingsContentBuilder` to its body. For example:

```swift
struct PlaybackSettings: SettingsContent {
    @Binding var autoplay: Bool
    @Binding var normalizeVolume: Bool

    @SettingsContentBuilder
    var body: some SettingsContent {
        SettingsPage("Playback") {
            Toggle("Autoplay", isOn: $autoplay).indexed("Autoplay")
        }
        SettingsPage("Audio") {
            Toggle("Normalize Volume", isOn: $normalizeVolume)
                .indexed("Normalize Volume")
        }
    }
}
```

Place `PlaybackSettings(autoplay: $autoplay, normalizeVolume: $normalizeVolume)` in a container’s `settingsBody`, just as the first example places `AccountSettings`. Supply those bindings from values in your app. The builder is already applied to container `settingsBody` properties and page and section content closures.

An ordinary `some View` can also appear among your settings, but SettingsKit does not inspect its internal layout for indexed controls. See <doc:AddingAppViews> for headers, dashboards, and views that explicitly contribute settings to search.

Use distinct settings identities for repeated declarations with the same title; <doc:SettingsKitArchitecture> shows two Account pages side by side. Search labels and terms are covered in <doc:IndexingAndSearch>. Navigation and scrolling are covered in <doc:PresentingSettings>.
