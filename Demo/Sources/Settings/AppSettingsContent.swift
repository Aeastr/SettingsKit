import SwiftUI
import SettingsKit

/// Semantic pages are independent of the phone and desktop navigation layouts.
struct AppSettingsContent: SettingsContainer {
    @Bindable var preferences: AppSettingsPreferences

    var body: some View { AppSettingsDemo(preferences: preferences) }

    var settingsBody: some SettingsContent {
        SettingsSection("Workspace") {
            profile
            sync
        }
        SettingsSection("Preferences") {
            general
            appearance
            notifications
            privacy
        }
        SettingsSection("Information", footer: "Changes are kept for this demo session.") {
            about
        }
    }

    private var profile: some SettingsContent {
        SettingsPage("Profile", systemImage: "person.crop.circle") {
            DemoSettingsIntroduction(title: "Profile", summary: "Make your workspace feel personal with a name of your choice.",
                                     symbol: "person.crop.circle", color: .blue)
            SettingsSection("Your Details") {
                TextField("Name", text: $preferences.displayName)
                    .indexed("Display Name", tags: ["profile", "personal", "name"])
                TextField("Workspace", text: $preferences.workspaceName)
                    .indexed("Workspace Name", tags: ["personal", "project"])
            }
        }
        .settingsSearchEntry(terms: ["account", "my name", "rename workspace"])
    }

    private var sync: some SettingsContent {
        SettingsPage("Sync & Storage", systemImage: "icloud") {
            DemoSettingsIntroduction(title: "Sync & Storage", summary: "Choose how your workspace stays up to date and what is available offline.",
                                     symbol: "icloud", color: .cyan)
            SettingsSection("Sync") {
                Toggle("Sync This Workspace", isOn: $preferences.syncEnabled)
                    .indexed("Sync This Workspace", tags: ["cloud", "backup", "devices"])
                Toggle("Use Cellular Data", isOn: $preferences.syncOnCellular)
                    .disabled(!preferences.syncEnabled)
                    .indexed("Use Cellular Data", tags: ["sync", "mobile", "network"])
            }
            SettingsSection("Storage") {
                SettingsPage("Storage Overview", systemImage: "internaldrive") {
                    AppSettingsStorageView(keepOffline: $preferences.keepOffline,
                                           offlineFieldID: preferences.offlineStorageFieldID)
                }
                .settingsTags(["disk", "documents", "download"])
            }
        }
        .settingsSearchEntry(terms: ["iCloud", "cloud storage", "offline files"])
    }

    private var general: some SettingsContent {
        SettingsPage("General", systemImage: "gearshape") {
            DemoSettingsIntroduction(title: "General", summary: "Set up your workspace and shortcuts to suit the way you work.",
                                     symbol: "gearshape", color: .gray)
            SettingsSection("Workspace") {
                Toggle("Restore Open Documents", isOn: $preferences.restoreWorkspace)
                    .indexed("Restore Open Documents", tags: ["startup", "reopen", "workspace"])
                Toggle("Confirm Before Closing", isOn: $preferences.confirmBeforeClosing)
                    .indexed("Confirm Before Closing", tags: ["warning", "documents"])
            }
            SettingsSection("Shortcuts") {
                SettingsPage("Keyboard Shortcuts", systemImage: "command") {
                    DemoSettingsIntroduction(title: "Keyboard Shortcuts", summary: "Reach your workspace quickly from the keyboard.",
                                             symbol: "command", color: .gray)
                    SettingsSection("Quick Access") {
                        Toggle("Enable Quick Access", isOn: $preferences.globalShortcut)
                            .indexed("Enable Quick Access", tags: ["global shortcut", "keyboard"])
                        LabeledContent("Shortcut", value: "⌘⇧Space")
                    }
                }
                .settingsSearchEntry(terms: ["hotkey", "quick access", "keyboard"])
            }
        }
    }

    private var appearance: some SettingsContent {
        SettingsPage("Appearance", systemImage: "paintpalette") {
            DemoSettingsIntroduction(title: "Appearance", summary: "Choose colors and text that make your workspace comfortable to use.",
                                     symbol: "paintpalette", color: .indigo)
            SettingsSection("Colors") {
                Picker("Theme", selection: $preferences.theme) {
                    ForEach(["System", "Light", "Dark"], id: \.self) { Text($0).tag($0) }
                }
                .indexed("Theme", tags: ["appearance", "light", "dark", "system"])
                Picker("Accent Color", selection: $preferences.accent) {
                    ForEach(["Indigo", "Blue", "Green", "Orange"], id: \.self) { Text($0).tag($0) }
                }
                .indexed("Accent Color", tags: ["tint", "appearance", "colour"])
            }
            SettingsSection("Reading & Motion") {
                Toggle("Larger Text", isOn: $preferences.largerText)
                    .indexed("Larger Text", tags: ["font", "size", "reading", "accessibility"])
                Toggle("Reduce Animations", isOn: $preferences.reduceAnimations)
                    .indexed("Reduce Animations", tags: ["motion", "accessibility"])
            }
            SettingsSection("Preview") {
                Label("A little more room to focus", systemImage: "doc.text")
                    .font(preferences.largerText ? .title3 : .body)
                    .foregroundStyle(preferences.accentColor)
                    .padding(.vertical, 8)
            }
        }
        .settingsSearchEntry(terms: ["personalization", "customize", "colour scheme"])
    }

    private var notifications: some SettingsContent {
        SettingsPage("Notifications", systemImage: "bell.badge") {
            DemoSettingsIntroduction(title: "Notifications", summary: "Choose which updates reach you and when to leave room for quiet.",
                                     symbol: "bell.badge", color: .red)
            SettingsSection("Updates") {
                Toggle("Allow Notifications", isOn: $preferences.notificationsEnabled)
                    .indexed("Allow Notifications", tags: ["alerts", "banners", "updates"])
                Toggle("Show Previews", isOn: $preferences.showPreviews)
                    .disabled(!preferences.notificationsEnabled)
                    .indexed("Show Previews", tags: ["notifications", "privacy", "content"])
                Toggle("Daily Summary", isOn: $preferences.dailySummary)
                    .disabled(!preferences.notificationsEnabled)
                    .indexed("Daily Summary", tags: ["digest", "scheduled", "notifications"])
            }
            SettingsSection("Schedule") {
                SettingsPage("Quiet Hours", systemImage: "moon") {
                    DemoSettingsIntroduction(title: "Quiet Hours", summary: "Set aside time without workspace notifications.",
                                             symbol: "moon", color: .purple)
                    SettingsSection("Quiet Hours") {
                        Toggle("Enable Quiet Hours", isOn: $preferences.quietHours)
                            .indexed("Enable Quiet Hours", tags: ["do not disturb", "sleep", "schedule"])
                        Picker("From", selection: $preferences.quietStart) {
                            ForEach(["20:00", "21:00", "22:00", "23:00"], id: \.self) { Text($0).tag($0) }
                        }
                        .disabled(!preferences.quietHours)
                        .indexed("Quiet Hours Start", tags: ["evening", "schedule"])
                        Picker("Until", selection: $preferences.quietEnd) {
                            ForEach(["06:00", "07:00", "08:00", "09:00"], id: \.self) { Text($0).tag($0) }
                        }
                        .disabled(!preferences.quietHours)
                        .indexed("Quiet Hours End", tags: ["morning", "schedule"])
                    }
                }
                .settingsSearchEntry(terms: ["do not disturb", "mute at night", "notification schedule"])
            }
        }
    }

    private var privacy: some SettingsContent {
        SettingsPage("Privacy", systemImage: "hand.raised") {
            DemoSettingsIntroduction(title: "Privacy", summary: "Control access to your workspace and the information you share.",
                                     symbol: "hand.raised", color: .blue)
            SettingsSection("Access") {
                Toggle("Require Authentication", isOn: $preferences.requireAuthentication)
                    .indexed("Require Authentication", tags: ["lock", "security", "password", "Face ID", "Touch ID"])
            }
            SettingsSection("Sharing") {
                Toggle("Share Usage Analytics", isOn: $preferences.shareAnalytics)
                    .indexed("Share Usage Analytics", tags: ["diagnostics", "data", "tracking"])
            }
        }
    }

    private var about: some SettingsContent {
        SettingsPage("About This Example", systemImage: "info.circle") {
            DemoSettingsIntroduction(title: "About This Example", summary: "Explore a small app’s settings with the same pages on iOS and macOS.",
                                     symbol: "info.circle", color: .gray)
            SettingsSection("Example App") {
                LabeledContent("Workspace", value: preferences.workspaceName)
                LabeledContent("Storage", value: "In memory")
                Link("SettingsKit on GitHub", destination: URL(string: "https://github.com/Aeastr/SettingsKit")!)
                    .indexed("SettingsKit on GitHub", tags: ["source", "documentation", "repository"])
                    .settingsSearchEntry(kind: .action)
            }
            SettingsSection("Reset", footer: "Restores only the preferences in this app-settings example.") {
                ResetExamplePreferences(preferences: preferences)
                    .indexed("Reset Example Preferences", tags: ["restore defaults", "start again"])
                    .settingsSearchEntry(kind: .action)
            }
        }
    }
}

private struct ResetExamplePreferences: View {
    let preferences: AppSettingsPreferences
    @State private var showsConfirmation = false

    var body: some View {
        Button("Reset Example Preferences", role: .destructive) { showsConfirmation = true }
            .confirmationDialog("Reset example preferences?", isPresented: $showsConfirmation) {
                Button("Reset Preferences", role: .destructive) { preferences.reset() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Your app-settings changes from this session will be reset.")
            }
    }
}
