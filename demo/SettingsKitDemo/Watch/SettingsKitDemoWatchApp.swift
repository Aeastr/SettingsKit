import SwiftUI
import SettingsKit

@main
struct SettingsKitDemoWatch_Watch_AppApp: App {
    @State private var preferences = AppSettingsPreferences()

    var body: some Scene {
        WindowGroup {
            AppSettingsDemo(preferences: preferences)
        }
    }
}
