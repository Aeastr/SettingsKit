import SwiftUI
import SettingsKit

@main
struct SettingsKitDemoApp: App {
    @State private var preferences = AppSettingsPreferences()

    var body: some Scene {
        WindowGroup("Planner Settings") {
            AppSettingsDemo(preferences: preferences)
        }
        #if os(macOS)
        .defaultSize(width: 1020, height: 740)
        #endif

        #if os(macOS)
        Settings {
            AppSettingsDemo(preferences: preferences, layout: .toolbarTabs)
                .frame(minWidth: 760, minHeight: 560)
        }
        .defaultSize(width: 900, height: 700)
        #endif
    }
}
