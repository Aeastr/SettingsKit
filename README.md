<p align="center">
  <img src="Resources/icon/icon.png" alt="SettingsKit icon" width="96" height="96">
</p>

<h1 align="center">SettingsKit</h1>

<p align="center">
  Organize and search your app’s settings, pages, and actions while keeping control of presentation and storage.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/iOS-17%2B-555?style=flat" alt="iOS 17 or later">
  <img src="https://img.shields.io/badge/macOS-14%2B-555?style=flat" alt="macOS 14 or later">
  <img src="https://img.shields.io/badge/watchOS-10%2B-555?style=flat" alt="watchOS 10 or later">
  <img src="https://img.shields.io/badge/tvOS-17%2B-555?style=flat" alt="tvOS 17 or later">
  <img src="https://img.shields.io/badge/visionOS-1%2B-555?style=flat" alt="visionOS 1 or later">
  <img src="https://img.shields.io/badge/Swift-6.2%2B-F05138?style=flat" alt="Swift 6.2 or later">
</p>

## Preview

![Placeholder for an app-owned settings screen](Resources/Documentation/settings-screen.svg)

See the [demo and example flows](Demo/README.md) for navigation and search previews.

## Installation

Add SettingsKit with Swift Package Manager:

```swift
.package(url: "https://github.com/Aeastr/SettingsKit.git", from: "4.0.0")
```

Add the `SettingsKit` product to your app target.

<details>
<summary>Using a coding agent</summary>

Point your agent to the [documentation catalog](Sources/SettingsKit/SettingsKit.docc/SettingsKit.md) and [examples](Demo/README.md). The guides are Markdown files; API documentation lives beside the declarations in [Sources/SettingsKit](Sources/SettingsKit).

You can start with this prompt:

```text
Help me integrate SettingsKit into this project.

Identify the package version or commit we use, then read its README,
DocC guides, public API documentation, and relevant examples at that revision.

Keep settings values, persistence, validation, navigation, and appearance
owned by the app. Use SettingsKit for the settings hierarchy, indexing,
and search. Preserve stable identities and follow the documented search
and navigation contracts.

Adapt the integration to the project's existing structure and follow its
validation instructions.
```

</details>

## Usage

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
                .settingsNavigationControls()
                .navigationDestination(for: SettingsGroupConfiguration.self) { group in
                    Form { group.content }
                        .navigationTitle(group.title)
                        .settingsNavigationControls()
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

Present `AppSettings()` in your app. Page titles are searchable; controls opt in with `.indexed(...)`. Search returns navigation data; your app renders each result and opens its destination. Use your own model or storage for persistent values. See [app-owned presentation](Sources/SettingsKit/SettingsKit.docc/Presentation/PresentingSettings.md) for handling reveal requests and scrolling to matched settings.

## Documentation

- [Getting started](Sources/SettingsKit/SettingsKit.docc/Essentials/GettingStarted.md)
- [Building settings](Sources/SettingsKit/SettingsKit.docc/Composition/BuildingSettings.md)
- [Indexing and search](Sources/SettingsKit/SettingsKit.docc/Search/IndexingAndSearch.md)
- [App-owned presentation](Sources/SettingsKit/SettingsKit.docc/Presentation/PresentingSettings.md)
- [Migrating to version 4](Sources/SettingsKit/SettingsKit.docc/Essentials/MigratingToVersion4.md)

The [DocC catalog](Sources/SettingsKit/SettingsKit.docc/SettingsKit.md) includes API documentation and runtime details. Build documentation in Xcode to browse it. The [demo](Demo) shows one app’s settings, using a form on iOS and a sidebar on macOS with the same preferences model.

Version 4 removes both styling protocols and the implicit container presentation. Follow the migration guide when upgrading from 3.x.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for setup, validation, and release instructions.

## License

[MIT](LICENSE).
