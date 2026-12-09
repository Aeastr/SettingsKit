import SwiftUI

/// Session-only values for the fictional Planner settings demo.
@Observable
final class AppSettingsPreferences {
    var displayName = "Alex Morgan"
    var defaultList = "Personal"
    var startOfWeek = "Monday"
    var dailyGoal = 5
    var carryForward = true
    var showCompleted = false
    var defaultReminder = "At time of task"
    var focusMinutes = 25
    var breakMinutes = 5
    var longBreakMinutes = 15
    var autoStartBreaks = true
    var autoStartFocus = false
    var focusSound = "Bell"
    var syncEnabled = true
    var syncOnCellular = false
    var keepOffline = true
    var theme = "System"
    var accent = "Orange"
    var taskDensity = "Comfortable"
    var largerText = false
    var reduceAnimations = false
    var globalShortcut = true
    var launchAtLogin = false
    var showMenuBar = true
    var notificationsEnabled = true
    var showPreviews = true
    var morningPlan = true
    var morningTime = "08:00"
    var eveningReview = true
    var eveningTime = "18:00"
    var quietHours = true
    var quietStart = "22:00"
    var quietEnd = "07:00"
    var shareAnalytics = false
    var requireAuthentication = false
    var hapticsEnabled = true
    var completionHaptics = true
    var focusHaptics = true
    var hapticStrength = "Default"
    // Stable identity connects the app-owned storage editor to search and reveal.
    let offlineStorageFieldID = UUID()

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
        case "Indigo": .indigo
        default: .orange
        }
    }

    func reset() {
        displayName = "Alex Morgan"
        defaultList = "Personal"
        startOfWeek = "Monday"
        dailyGoal = 5
        carryForward = true
        showCompleted = false
        defaultReminder = "At time of task"
        focusMinutes = 25
        breakMinutes = 5
        longBreakMinutes = 15
        autoStartBreaks = true
        autoStartFocus = false
        focusSound = "Bell"
        syncEnabled = true
        syncOnCellular = false
        keepOffline = true
        theme = "System"
        accent = "Orange"
        taskDensity = "Comfortable"
        largerText = false
        reduceAnimations = false
        globalShortcut = true
        launchAtLogin = false
        showMenuBar = true
        notificationsEnabled = true
        showPreviews = true
        morningPlan = true
        morningTime = "08:00"
        eveningReview = true
        eveningTime = "18:00"
        quietHours = true
        quietStart = "22:00"
        quietEnd = "07:00"
        shareAnalytics = false
        requireAuthentication = false
        hapticsEnabled = true
        completionHaptics = true
        focusHaptics = true
        hapticStrength = "Default"
    }
}
