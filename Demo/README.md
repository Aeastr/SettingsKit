# SettingsKit demo

An example settings app built with SettingsKit, with a form on iOS and watchOS and a sidebar on macOS. The app supplies its controls, preferences model, and presentation.

Open `SettingsKitDemo.xcodeproj` in Xcode and run the demo. On macOS, open **Settings…** (⌘,) to try the tabbed presentation.

Start with:

- [AppSettingsContent](Sources/Settings/AppSettingsContent.swift) for the settings hierarchy and controls.
- [AppSettingsDemo](Sources/Settings/AppSettingsDemo.swift) for navigation and search presentation.
- [AppSettingsPreferences](Sources/Settings/AppSettingsPreferences.swift) for the shared preferences model. Values last for the current session.

See the [demo guide](Guide.md) for a walkthrough of navigation, search, and indexing an existing editor, or [Getting started](../Sources/SettingsKit/SettingsKit.docc/Essentials/GettingStarted.md) to integrate SettingsKit into your app.
