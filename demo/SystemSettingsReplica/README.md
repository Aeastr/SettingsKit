# System Settings replica

A standalone macOS demo using the local SettingsKit library. Generic accounts, devices, and networks replace personal information. Controls update the demo’s persisted model, including simulated Wi-Fi connections and shared network state.

The replica is a work in progress: individual panes still need visual review against System Settings.

## Run in Xcode

Open `SystemSettingsReplica.xcodeproj`, select the **SystemSettingsReplica** scheme and **My Mac**, then run. The project includes the app and its hosted model-test target. Use Product → Test to run the tests.

The project references SettingsKit at `../..` and the shared SettingsKit icon at `../../assets/icon/icon.icon`. `Sources/` contains the app, `Resources/` contains the pane catalog, and `Tests/` contains model tests. This demo is independent of the Planner demo in `../SettingsKitDemo/`.

## Command-line validation

Run `Tools/build.sh` to build and test, or `Tools/build.sh --build-only` to build. The helper uses Xcode’s macOS SDK, a project-scoped lock, and temporary DerivedData outside the repository. It removes its compiled intermediates on completion and copies the runnable app to `/private/tmp/settingskit-replica-deliverables/System Settings Demo.app`.

Keep reference screenshots, overlays, and comparison artifacts outside the repository, such as `/private/tmp/settingskit-replica-evidence/`.
