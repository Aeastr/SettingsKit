# Adding App Views

Place your app’s SwiftUI views inside settings, and choose which of their controls should participate in search. For composing pages and sections from settings declarations, see <doc:BuildingSettings>.

## Place an ordinary view in settings

Settings content accepts ordinary SwiftUI views alongside indexed controls. Define your header as a normal view:

```swift
struct AccountIntroduction: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Account")
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
            Text("Keep your settings available across your devices.")
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 8)
    }
}
```

Inside your container’s `settingsBody`, place the header alongside a Sync section. Here `$syncEnabled` is a binding to a value owned by your app:

```swift
SettingsPage("Account") {
    SettingsSection {
        AccountIntroduction()
    }
    SettingsSection("Sync") {
        Toggle("Sync Enabled", isOn: $syncEnabled)
            .indexed("Sync Enabled", tags: ["cloud", "devices"])
    }
}
```

The header displays as ordinary content. Search can find the Account page and the indexed toggle; the header itself adds no search entry. Use `.indexed(...)` when a custom view should be searchable. Keep nested settings content typed as `SettingsContent` when composing a reusable hierarchy that contains indexed controls.

## Open an ordinary view as a page

Use ``SettingsPage`` to open any app-owned SwiftUI view. An ordinary view renders as supplied, and SettingsKit indexes the page's title and tags without inspecting the view's internal controls. For example, inside `settingsBody`, where `StorageDashboard` is your app's view:

```swift
SettingsPage("Storage") {
    StorageDashboard()
}
.settingsTags(["disk", "cache"])
```

No special page type or `.unindexed()` modifier is needed for an ordinary SwiftUI view. The app's destination shell chooses how to display the page's content, including whether to place it inside a form or another layout.

When the content conforms to ``SettingsContent``, its declared pages and indexed controls contribute to search. Apply `.unindexed()` to that content when you want only the containing page to be searchable:

```swift
SettingsPage("Storage") {
    StorageSettings().unindexed()
}
```

Here, `StorageSettings` is an app-defined `SettingsContent` component. To make controls inside your own SwiftUI layout searchable, conform the view to ``SettingsContent`` and supply its search nodes through `makeNodes(in:)`. The next section shows that pattern using the demo’s Storage Overview screen.

## Report search metadata from an existing editor

An existing editor may already describe its fields separately from its SwiftUI layout. You can use those descriptions to supply search entries without changing how the editor draws its controls.

The following ``SettingsContent`` adapter builds one search node per field. `EditorField` carries a stable identifier, visible label, search title and keywords, and the binding used by the existing editor:

```swift
struct EditorField: Identifiable {
    // Supplied by the editor's model: stable across view reconstruction and
    // distinct across fields and editor instances in the settings hierarchy.
    let id: UUID
    let label: String
    let searchTitle: String
    let keywords: [String]
    let isOn: Binding<Bool>
}

struct SearchableEditor: SettingsContent {
    let fields: [EditorField]

    var body: some View {
        ExistingEditor(fields: fields)
    }

    func makeNodes(in scope: SettingsContentScope) -> [SettingsNode] {
        searchNodes
    }

    func makeNodes() -> [SettingsNode] {
        searchNodes
    }

    private var searchNodes: [SettingsNode] {
        fields.map { field in
            .item(id: field.id, title: field.searchTitle,
                  tags: field.keywords, searchable: true)
        }
    }
}

struct ExistingEditor: View {
    let fields: [EditorField]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(fields) { field in
                Toggle(field.label, isOn: field.isOn)
                    .id(field.id)
            }
        }
    }
}
```

Place the adapter inside a regular page, supplying descriptors from your app's model:

```swift
SettingsPage("Storage Overview", systemImage: "internaldrive") {
    SearchableEditor(fields: storageFields)
}
```

The adapter reports metadata without building hidden controls or forwarding a `SettingsSection`. The existing editor renders its normal UI. Search uses the containing page's route, and the matching `.id(field.id)` anchor lets the app's reveal handler scroll to a field. Keep these raw IDs stable and unique within the hierarchy; the adapter is responsible for identity because it constructs nodes directly.

This example contributes leaf entries inside an existing page, so it needs no live destination registrations. The scope parameter is unused here; when forwarding to built-in settings content, pass that scope through to preserve its host-local registrations.

The demo's `AppSettingsStorageView` uses this pattern in **Sync & Storage → Storage Overview**. Its `WorkspaceStorageEditor` contains no SettingsKit declarations. Search for “without internet” to open the page and reveal **Keep Available Offline**.

To make a header’s visibility affect the navigation title, coordinate it with the app’s page presentation; see <doc:PresentingSettings>.
