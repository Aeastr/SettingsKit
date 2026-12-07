# SettingsKit demo

One app’s settings, with a form on iOS and watchOS and a persistent sidebar on macOS. The app owns its navigation, controls, values, and appearance; SettingsKit supplies the hierarchy and search.

Open `SettingsKitDemo.xcodeproj` in Xcode. Start with [AppSettingsContent](Sources/Settings/AppSettingsContent.swift) for the pages and controls, [AppSettingsDemo](Sources/Settings/AppSettingsDemo.swift) for presentation, and [AppSettingsPreferences](Sources/Settings/AppSettingsPreferences.swift) for the shared, session-only values. On macOS, the main window uses the sidebar. Open **Settings…** from the app menu (⌘,) for the classic icon-and-label tabs across the top. The tabbed window omits search. Both windows edit the same model; [AppSettingsTabs](Sources/Settings/AppSettingsTabs.swift) supplies the tabbed presentation.

## Settings screen

![Placeholder for an app-owned settings screen](../Resources/Documentation/settings-screen.svg)

## Navigation flow

![Placeholder for navigating from settings to a page and a nested destination](../Resources/Documentation/navigation-flow.svg)

## Search flow

![Placeholder for entering a query, viewing results, and opening a matching destination](../Resources/Documentation/search-flow.svg)

These images reserve space for captures of the demo.

## Search and presentation

The demo uses SettingsKit’s `.settingsNavigationControls()` on its root and destination views. On macOS, Back and Forward remain visible in the navigation toolbar and become disabled when unavailable. On iOS, native Back and swipe navigation stay in place; Forward appears at the top leading edge only when there is forward history. Its appearance and removal animate, respecting Reduce Motion. Forward supports ⌘]; the macOS Back control supports ⌘[.

Try opening General, then Keyboard Shortcuts, then selecting another category on macOS. Back restores the previous category and its nested page; Forward returns to the later visit. Opening a new destination after going back replaces the forward history. Search destinations join the same history. Each window keeps its own history.

`SettingsHost` maintains each window’s history automatically. Apps can use the built-in toolbar modifier or build their own controls with `context.canGoBack`, `context.canGoForward`, `context.goBack()`, and `context.goForward()`.

Try “hotkey” to find Keyboard Shortcuts, “do not disturb” to find Quiet Hours, or “cloud” to find Sync & Storage. Results open the normal settings pages. [DemoSettingsPresentation](Sources/Shared/DemoSettingsPresentation.swift) draws result rows, opens nested pages, and scrolls to matched controls.

The introductory headers and scrolling navigation title are app-owned SwiftUI views. watchOS omits the headers and trailing summaries, uses compact category rows, and keeps search on the root screen. See [Presenting Settings](../Sources/SettingsKit/SettingsKit.docc/Presentation/PresentingSettings.md) for how the header reports its visibility to the page.

## Reporting an existing editor's fields to search

Open **Sync & Storage → Storage Overview**, or search for “without internet” to find **Keep Available Offline** inside it. [AppSettingsStorageView](Sources/Settings/AppSettingsStorageView.swift) adapts an app-defined field schema to SettingsKit: `makeNodes(in:)` maps each descriptor directly to a `SettingsNode.item`.

`WorkspaceStorageEditor` is an ordinary SwiftUI view with no SettingsKit declarations or `.indexed(...)` modifiers. It renders the descriptors and gives each field an `.id(field.id)` anchor. The adapter uses those same IDs for search, so a result can open Storage Overview and reveal the field. The preferences model owns the field identity; rebuilding the view preserves it, and a different model gets its own identity. The workspace summary stays display-only.

This pattern suits existing editors or plugin-provided schemas whose search metadata comes from data. For ordinary settings controls, use `.indexed(...)` and the built-in page and section declarations. See [Adding App Views](../Sources/SettingsKit/SettingsKit.docc/Composition/AddingAppViews.md) for the direct metadata example.
