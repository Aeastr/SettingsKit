# SettingsKit demo

Settings for **Planner**, a fictional, generic daily planner. The demo implements the settings experience, with shared content and platform-specific options.

The iPhone overview includes an account row and categories for planning, focus, appearance, reminders, sync, and privacy. Mac opens Planning in a sidebar, with startup, menu bar, and keyboard options. Watch keeps planning, focus, reminders, haptics, and about in a compact hierarchy. Controls use session-only sample values; they do not change device settings or connect to an account, notification service, or iCloud.

For preview images, use the iPhone settings overview, Mac Planning pane, and Watch Focus pane. Appearance → Theme switches the iPhone and Mac between System, Light, and Dark; the Watch uses its native dark presentation. Thumbnail composition and exported images are separate work.

Open `SettingsKitDemo.xcodeproj` in Xcode and run the demo. On macOS, open **Settings…** (⌘,) to try the tabbed presentation.

Start with:

- [AppSettingsContent](Sources/Settings/AppSettingsContent.swift) for the settings hierarchy and controls.
- [AppSettingsDemo](Sources/Settings/AppSettingsDemo.swift) for navigation and search presentation.
- [AppSettingsPreferences](Sources/Settings/AppSettingsPreferences.swift) for the shared preferences model. Values last for the current session.

See the [demo guide](Guide.md) for a walkthrough of navigation, search, and indexing an existing editor, or [Getting started](../../Sources/SettingsKit/SettingsKit.docc/Essentials/GettingStarted.md) to integrate SettingsKit into your app.
