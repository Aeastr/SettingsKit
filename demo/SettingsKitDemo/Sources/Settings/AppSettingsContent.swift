import SwiftUI
import SettingsKit

/// A fictional planner's settings; the app supplies all controls and values.
struct AppSettingsContent: SettingsContainer {
    @Bindable var preferences: AppSettingsPreferences

    var body: some View { AppSettingsDemo(preferences: preferences) }

    var settingsBody: some SettingsContent {
        #if !os(watchOS)
        SettingsSection {
            account
        }
        #endif
        SettingsSection {
            planning
            focus
            #if !os(watchOS)
            appearance
            #endif
            reminders
            #if os(watchOS)
            haptics
            #endif
        }
        SettingsSection {
            #if !os(watchOS)
            sync
            privacy
            #endif
            about
        }
    }

    private var account: some SettingsContent {
        SettingsPage("Account", systemImage: "person.crop.circle") {
            DemoSettingsIntroduction(title: "Account", summary: "Keep your plans together across your devices.",
                                     symbol: "person.crop.circle", color: .blue)
            SettingsSection("Your Details") {
                TextField("Name", text: $preferences.displayName)
                    .indexed("Display Name", tags: ["account", "personal", "name"])
                LabeledContent("Apple Account", value: "alex@example.com")
            }
            SettingsSection("iCloud", footer: "Your lists, tasks, and routines stay up to date on your devices.") {
                Toggle("Sync with iCloud", isOn: $preferences.syncEnabled)
                    .indexed("Sync with iCloud", tags: ["account", "backup", "devices"])
                LabeledContent("Status", value: preferences.syncEnabled ? "Up to Date" : "Sync Off")
            }
        }
    }

    private var planning: some SettingsContent {
        SettingsPage("Planning", systemImage: "calendar") {
            DemoSettingsIntroduction(title: "Planning", summary: "Make room for what matters, one day at a time.",
                                     symbol: "calendar", color: .orange)
            #if !os(watchOS)
            SettingsSection("New Tasks") {
                Picker("Default List", selection: $preferences.defaultList) {
                    ForEach(["Personal", "Work", "Home"], id: \.self) { Text($0).tag($0) }
                }
                .indexed("Default List", tags: ["tasks", "inbox", "new"])
                Picker("Default Reminder", selection: $preferences.defaultReminder) {
                    ForEach(["At time of task", "5 minutes before", "15 minutes before", "None"], id: \.self) { Text($0).tag($0) }
                }
                .indexed("Default Reminder", tags: ["alert", "due", "new tasks"])
            }
            #endif
            SettingsSection("Your Day", footer: "Unfinished tasks can move to the next day automatically.") {
                Stepper("Daily Goal: \(preferences.dailyGoal) tasks", value: $preferences.dailyGoal, in: 1...20)
                    .indexed("Daily Goal", tags: ["target", "tasks", "daily"])
                Toggle("Carry Forward Unfinished Tasks", isOn: $preferences.carryForward)
                    .indexed("Carry Forward Unfinished Tasks", tags: ["overdue", "tomorrow", "reschedule"])
                #if !os(watchOS)
                Toggle("Show Completed Tasks", isOn: $preferences.showCompleted)
                    .indexed("Show Completed Tasks", tags: ["done", "finished", "list"])
                Picker("Start Week On", selection: $preferences.startOfWeek) {
                    ForEach(["Monday", "Sunday", "Saturday"], id: \.self) { Text($0).tag($0) }
                }
                .indexed("Start Week On", tags: ["calendar", "weekend"])
                #endif
            }
            #if os(macOS)
            SettingsSection("On This Mac") {
                Toggle("Open at Login", isOn: $preferences.launchAtLogin)
                    .indexed("Open at Login", tags: ["startup", "launch"])
                Toggle("Show in Menu Bar", isOn: $preferences.showMenuBar)
                    .indexed("Show in Menu Bar", tags: ["quick access", "menu"])
                SettingsPage("Keyboard Shortcuts", systemImage: "command") {
                    DemoSettingsIntroduction(title: "Keyboard Shortcuts", summary: "Add a task or find your next step without leaving the keyboard.",
                                             symbol: "command", color: .gray)
                    SettingsSection("Quick Entry") {
                        Toggle("Enable Quick Entry Shortcut", isOn: $preferences.globalShortcut)
                            .indexed("Enable Quick Entry Shortcut", tags: ["global shortcut", "hotkey"])
                        LabeledContent("Add a Task", value: "⌘⇧Space")
                    }
                    SettingsSection("Navigation") {
                        LabeledContent("Show Today", value: "⌘1")
                        LabeledContent("Show Upcoming", value: "⌘2")
                        LabeledContent("Find a Task", value: "⌘F")
                    }
                }
                .settingsSearchEntry(terms: ["hotkey", "quick entry", "keyboard"])
            }
            #endif
        }
        .settingsSearchEntry(terms: ["schedule", "daily plan", "task defaults"])
    }

    private var focus: some SettingsContent {
        SettingsPage("Focus", systemImage: "timer") {
            DemoSettingsIntroduction(title: "Focus", summary: "Set a comfortable rhythm for focused work and time to recharge.",
                                     symbol: "timer", color: .purple)
            SettingsSection("Session Length") {
                Picker("Focus", selection: $preferences.focusMinutes) {
                    ForEach([15, 25, 30, 45, 60], id: \.self) { Text("\($0) min").tag($0) }
                }
                .indexed("Focus Duration", tags: ["timer", "pomodoro", "session"])
                Picker("Short Break", selection: $preferences.breakMinutes) {
                    ForEach([3, 5, 10, 15], id: \.self) { Text("\($0) min").tag($0) }
                }
                .indexed("Short Break", tags: ["rest", "timer"])
                #if !os(watchOS)
                Picker("Long Break", selection: $preferences.longBreakMinutes) {
                    ForEach([15, 20, 30], id: \.self) { Text("\($0) min").tag($0) }
                }
                .indexed("Long Break", tags: ["rest", "timer"])
                #endif
            }
            SettingsSection("Next Session") {
                Toggle("Auto-Start Breaks", isOn: $preferences.autoStartBreaks)
                    .indexed("Auto-Start Breaks", tags: ["automatic", "timer"])
                Toggle("Auto-Start Focus", isOn: $preferences.autoStartFocus)
                    .indexed("Auto-Start Focus", tags: ["automatic", "session"])
            }
            #if !os(watchOS)
            SettingsSection("Sound") {
                Picker("Session End", selection: $preferences.focusSound) {
                    ForEach(["Bell", "Chime", "None"], id: \.self) { Text($0).tag($0) }
                }
                .indexed("Session End Sound", tags: ["audio", "bell", "timer"])
            }
            #endif
        }
    }

    private var appearance: some SettingsContent {
        SettingsPage("Appearance", systemImage: "paintpalette") {
            DemoSettingsIntroduction(title: "Appearance", summary: "Choose the colors and layout for your daily plan.",
                                     symbol: "paintpalette", color: .indigo)
            SettingsSection("Colors") {
                Picker("Theme", selection: $preferences.theme) {
                    ForEach(["System", "Light", "Dark"], id: \.self) { Text($0).tag($0) }
                }
                .indexed("Theme", tags: ["appearance", "light", "dark", "system"])
                Picker("Accent Color", selection: $preferences.accent) {
                    ForEach(["Orange", "Blue", "Green", "Indigo"], id: \.self) { Text($0).tag($0) }
                }
                .indexed("Accent Color", tags: ["tint", "appearance", "colour"])
            }
            SettingsSection("Task List") {
                Picker("Spacing", selection: $preferences.taskDensity) {
                    ForEach(["Comfortable", "Compact"], id: \.self) { Text($0).tag($0) }
                }
                .indexed("Task Spacing", tags: ["density", "layout", "compact"])
                Toggle("Larger Text", isOn: $preferences.largerText)
                    .indexed("Larger Text", tags: ["font", "size", "accessibility"])
                Toggle("Reduce Animations", isOn: $preferences.reduceAnimations)
                    .indexed("Reduce Animations", tags: ["motion", "accessibility"])
            }
            SettingsSection("Preview") {
                VStack(alignment: .leading, spacing: preferences.taskDensity == "Compact" ? 6 : 16) {
                    Label("Plan a little time outside", systemImage: "circle")
                    Label("Read a chapter", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .font(preferences.largerText ? .title3 : .body)
                .foregroundStyle(preferences.accentColor)
                .padding(.vertical, 8)
            }
        }
        .settingsSearchEntry(terms: ["personalization", "customize", "colour scheme"])
    }

    private var reminders: some SettingsContent {
        SettingsPage("Reminders", systemImage: "bell.badge") {
            DemoSettingsIntroduction(title: "Reminders", summary: "A gentle nudge for your plans, with room for quiet.",
                                     symbol: "bell.badge", color: .red)
            SettingsSection("Task Alerts") {
                Toggle("Allow Reminders", isOn: $preferences.notificationsEnabled)
                    .indexed("Allow Reminders", tags: ["notifications", "alerts", "due"])
                Toggle("Show Task Titles", isOn: $preferences.showPreviews)
                    .disabled(!preferences.notificationsEnabled)
                    .indexed("Show Task Titles", tags: ["previews", "notifications", "privacy"])
            }
            SettingsSection("Daily Routine") {
                Toggle("Morning Plan", isOn: $preferences.morningPlan)
                    .disabled(!preferences.notificationsEnabled)
                    .indexed("Morning Plan", tags: ["daily", "routine", "summary"])
                Picker("Morning Time", selection: $preferences.morningTime) {
                    ForEach(["07:00", "08:00", "09:00"], id: \.self) { Text($0).tag($0) }
                }
                .disabled(!preferences.notificationsEnabled || !preferences.morningPlan)
                .indexed("Morning Plan Time", tags: ["schedule", "daily"])
                Toggle("Evening Review", isOn: $preferences.eveningReview)
                    .disabled(!preferences.notificationsEnabled)
                    .indexed("Evening Review", tags: ["daily", "routine", "summary"])
                Picker("Evening Time", selection: $preferences.eveningTime) {
                    ForEach(["17:00", "18:00", "19:00", "20:00"], id: \.self) { Text($0).tag($0) }
                }
                .disabled(!preferences.notificationsEnabled || !preferences.eveningReview)
                .indexed("Evening Review Time", tags: ["schedule", "daily"])
            }
            SettingsSection {
                SettingsPage("Quiet Hours", systemImage: "moon") {
                    DemoSettingsIntroduction(title: "Quiet Hours", summary: "Choose when to pause your reminders.",
                                             symbol: "moon", color: .purple)
                    SettingsSection("Schedule") {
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

    private var haptics: some SettingsContent {
        SettingsPage("Haptics", systemImage: "waveform") {
            SettingsSection("Feedback") {
                Toggle("Haptic Feedback", isOn: $preferences.hapticsEnabled)
                    .indexed("Haptic Feedback", tags: ["vibration", "watch"])
                Picker("Strength", selection: $preferences.hapticStrength) {
                    ForEach(["Default", "Prominent"], id: \.self) { Text($0).tag($0) }
                }
                .disabled(!preferences.hapticsEnabled)
                .indexed("Haptic Strength", tags: ["prominent", "vibration"])
            }
            SettingsSection("Play Haptics For") {
                Toggle("Completed Tasks", isOn: $preferences.completionHaptics)
                    .disabled(!preferences.hapticsEnabled)
                    .indexed("Completed Task Haptics", tags: ["done", "feedback"])
                Toggle("Focus Sessions", isOn: $preferences.focusHaptics)
                    .disabled(!preferences.hapticsEnabled)
                    .indexed("Focus Session Haptics", tags: ["timer", "feedback"])
            }
        }
    }

    private var sync: some SettingsContent {
        SettingsPage("Sync & Storage", systemImage: "icloud") {
            DemoSettingsIntroduction(title: "Sync & Storage", summary: "Keep your plans up to date and ready when you are offline.",
                                     symbol: "icloud", color: .cyan)
            SettingsSection("iCloud") {
                Toggle("Sync with iCloud", isOn: $preferences.syncEnabled)
                    .indexed("Sync with iCloud", tags: ["cloud", "backup", "devices"])
                LabeledContent("Status", value: preferences.syncEnabled ? "Up to Date" : "Sync Off")
                #if os(iOS)
                Toggle("Use Cellular Data", isOn: $preferences.syncOnCellular)
                    .disabled(!preferences.syncEnabled)
                    .indexed("Use Cellular Data", tags: ["sync", "mobile", "network"])
                #endif
            }
            SettingsSection("On This Device") {
                SettingsPage("Storage Overview", systemImage: "internaldrive") {
                    AppSettingsStorageView(keepOffline: $preferences.keepOffline,
                                           offlineFieldID: preferences.offlineStorageFieldID)
                }
                .settingsTags(["disk", "tasks", "download"])
            }
        }
        .settingsSearchEntry(terms: ["iCloud", "cloud storage", "offline tasks"])
    }

    private var privacy: some SettingsContent {
        SettingsPage("Privacy", systemImage: "hand.raised") {
            DemoSettingsIntroduction(title: "Privacy", summary: "Choose how to protect your plans and what you share.",
                                     symbol: "hand.raised", color: .blue)
            SettingsSection("Access") {
                Toggle("Lock Planner", isOn: $preferences.requireAuthentication)
                    .indexed("Lock Planner", tags: ["security", "password", "Face ID", "Touch ID"])
            }
            SettingsSection("Notifications") {
                Toggle("Show Task Titles", isOn: $preferences.showPreviews)
                    .indexed("Show Task Titles", tags: ["previews", "content"])
            }
            SettingsSection("Sharing") {
                Toggle("Share Usage Analytics", isOn: $preferences.shareAnalytics)
                    .indexed("Share Usage Analytics", tags: ["diagnostics", "data", "tracking"])
            }
        }
    }

    private var about: some SettingsContent {
        SettingsPage("About Planner", systemImage: "info.circle") {
            DemoSettingsIntroduction(title: "Planner", summary: "A little space for your day.",
                                     symbol: "checklist", color: .orange)
            SettingsSection("Planner") {
                LabeledContent("Version", value: "1.0 (1)")
                LabeledContent("Made with", value: "SettingsKit")
                Link("SettingsKit on GitHub", destination: URL(string: "https://github.com/Aeastr/SettingsKit")!)
                    .indexed("SettingsKit on GitHub", tags: ["source", "documentation", "help"])
                    .settingsSearchEntry(kind: .action)
            }
            SettingsSection("Reset") {
                ResetExamplePreferences(preferences: preferences)
                    .indexed("Reset Preferences", tags: ["restore defaults", "start again"])
                    .settingsSearchEntry(kind: .action)
            }
        }
    }
}

private struct ResetExamplePreferences: View {
    let preferences: AppSettingsPreferences
    @State private var showsConfirmation = false

    var body: some View {
        Button("Reset Preferences", role: .destructive) { showsConfirmation = true }
            .confirmationDialog("Reset preferences?", isPresented: $showsConfirmation) {
                Button("Reset Preferences", role: .destructive) { preferences.reset() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This restores the default settings for Planner.")
            }
    }
}
