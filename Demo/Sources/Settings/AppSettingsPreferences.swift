import SwiftUI

/// Session-only values for the focused app-settings example.
@Observable
final class AppSettingsPreferences {
    var displayName = "Alex Morgan"
    var workspaceName = "Personal"
    var syncEnabled = true
    var syncOnCellular = false
    // Field identity belongs to this model, so rebuilding the editor keeps its
    // search/reveal anchor and another workspace gets a different identity.
    let offlineStorageFieldID = UUID()
    var keepOffline = true
    var theme = "System"
    var accent = "Indigo"
    var largerText = false
    var reduceAnimations = false
    var restoreWorkspace = true
    var confirmBeforeClosing = true
    var globalShortcut = true
    var notificationsEnabled = true
    var showPreviews = true
    var dailySummary = false
    var quietHours = false
    var quietStart = "22:00"
    var quietEnd = "07:00"
    var shareAnalytics = false
    var requireAuthentication = false

    var colorScheme: ColorScheme? {
        switch theme {
        case "Light": .light
        case "Dark": .dark
        default: nil
        }
    }

    var accentColor: Color {
        switch accent {
        case "Blue": .blue
        case "Green": .green
        case "Orange": .orange
        default: .indigo
        }
    }

    func reset() {
        displayName = "Alex Morgan"
        workspaceName = "Personal"
        syncEnabled = true
        syncOnCellular = false
        keepOffline = true
        theme = "System"
        accent = "Indigo"
        largerText = false
        reduceAnimations = false
        restoreWorkspace = true
        confirmBeforeClosing = true
        globalShortcut = true
        notificationsEnabled = true
        showPreviews = true
        dailySummary = false
        quietHours = false
        quietStart = "22:00"
        quietEnd = "07:00"
        shareAnalytics = false
        requireAuthentication = false
    }
}
