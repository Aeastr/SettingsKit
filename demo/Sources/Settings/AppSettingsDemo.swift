import SwiftUI
import SettingsKit

/// One hierarchy presented as a phone form, desktop sidebar, or preferences tabs.
struct AppSettingsDemo: View {
    @Bindable var preferences: AppSettingsPreferences
    #if os(macOS)
    var layout: AppSettingsMacLayout = .sidebar
    #endif

    var body: some View {
        SettingsHost(container: AppSettingsContent(preferences: preferences)) { context in
            Group {
                #if os(macOS)
                switch layout {
                case .sidebar:
                    AppSettingsSidebar(context: context, preferences: preferences)
                case .toolbarTabs:
                    AppSettingsTabs(context: context)
                }
                #else
                NavigationStack(path: context.navigationPath) {
                    DemoSettingsReveal(context: context) {
                        Form {
                            AppSettingsRoot(context: context, preferences: preferences)
                        }
                        #if os(iOS)
                        .environment(\.defaultMinListRowHeight, 49)
                        #endif
                    }
                    .navigationTitle("Settings")
                    .searchable(text: context.searchText, prompt: "Search settings")
                    .settingsNavigationControls()
                    .navigationDestination(for: SettingsGroupConfiguration.self) { group in
                        DemoSettingsDestination(group: group, context: context)
                    }
                }
                #endif
            }
        }
        .tint(preferences.accentColor)
        .preferredColorScheme(preferences.colorScheme)
        .environment(\.demoReducesAnimations, preferences.reduceAnimations)
    }
}

#if os(macOS)
enum AppSettingsMacLayout {
    case sidebar, toolbarTabs
}

private struct AppSettingsSidebar: View {
    let context: SettingsPresentationContext
    let preferences: AppSettingsPreferences

    var body: some View {
        NavigationSplitView {
            DemoSettingsReveal(context: context) {
                if context.isSearching {
                    List {
                        DemoSettingsSearchResults(query: context.searchText.wrappedValue, results: context.searchResults, compact: true) {
                            context.open($0.destination, style: .split)
                        }
                    }
                    .listStyle(.sidebar)
                } else {
                    List(selection: selection) {
                        AppSettingsRoot(context: context, preferences: preferences, usesSidebar: true)
                    }
                    .listStyle(.sidebar)
                }
            }
            .demoSidebarWidth(min: 220, ideal: 240, max: 300)
            .navigationTitle("Settings")
            .searchable(text: context.searchText, placement: .sidebar, prompt: "Search settings")
            .searchSuggestions {
                DemoSettingsRecentPages(context: context, query: context.searchText, style: .split)
            }
        } detail: {
            NavigationStack(path: context.navigationPath) {
                Group {
                    if let group = context.selectedGroup.wrappedValue {
                        DemoSettingsDestination(group: group, context: context, style: .split)
                            .id(group.id)
                    } else {
                        ContentUnavailableView("Settings", systemImage: "slider.horizontal.3",
                                               description: Text("Choose a category to get started."))
                            .settingsNavigationControls()
                    }
                }
                .navigationDestination(for: SettingsGroupConfiguration.self) { group in
                    DemoSettingsDestination(group: group, context: context, style: .split)
                }
            }
        }
        .task(id: context.nodes.flatMap { $0.children ?? [] }.map(\.id)) {
            guard context.selectedGroup.wrappedValue == nil,
                  let planning = context.nodes.flatMap({ $0.children ?? [] }).first(where: { $0.title == "Planning" })
            else { return }
            context.open(SettingsDestination(pageIDs: [planning.id]), style: .split)
        }
    }

    private var selection: Binding<UUID?> {
        Binding {
            context.selectedGroup.wrappedValue?.id
        } set: { id in
            guard id != context.selectedGroup.wrappedValue?.id else { return }
            // Selection owns root navigation; a NavigationLink here would also
            // ask NavigationSplitView to update the detail in the same frame.
            if let id {
                context.open(SettingsDestination(pageIDs: [id]), style: .split)
            } else {
                context.navigationPath.wrappedValue = NavigationPath()
                context.selectedGroup.wrappedValue = nil
            }
        }
    }
}
#endif

private struct AppSettingsRoot: View {
    let context: SettingsPresentationContext
    let preferences: AppSettingsPreferences
    var usesSidebar = false
    #if os(iOS)
    @Environment(\.isSearching) private var searchIsFocused
    #endif

    var body: some View {
        if context.isSearching {
            DemoSettingsSearchResults(query: context.searchText.wrappedValue, results: context.searchResults) {
                context.open($0.destination, style: usesSidebar ? .split : .stack)
            }
        } else if showsRecentPages {
            #if os(iOS)
            DemoSettingsRecentPages(context: context, query: context.searchText, style: .stack)
            #endif
        } else {
            ForEach(context.nodes) { section in
                Section {
                    ForEach(section.children ?? []) { page in
                        if let group = context.groupConfiguration(for: page) {
                            if usesSidebar {
                                AppSettingsCategoryRow(node: page, preferences: preferences, compact: true)
                                    .tag(page.id)
                                    .id(page.id)
                            } else {
                                NavigationLink(value: group) {
                                    AppSettingsCategoryRow(node: page, preferences: preferences, compact: false)
                                }
                                #if os(iOS)
                                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 20))
                                #endif
                                .id(page.id)
                            }
                        }
                    }
                } header: {
                    if !section.title.isEmpty {
                        Text(section.title)
                    }
                } footer: {
                    if !usesSidebar, let footer = context.groupConfiguration(for: section)?.footer {
                        Text(footer)
                    }
                }
            }
        }
    }

    private var showsRecentPages: Bool {
        #if os(iOS)
        searchIsFocused && !context.isSearching
        #else
        false
        #endif
    }
}

private struct AppSettingsCategoryRow: View {
    let node: SettingsNode
    let preferences: AppSettingsPreferences
    let compact: Bool

    var body: some View {
        #if os(watchOS)
        HStack(spacing: 8) {
            DemoSettingsIcon(symbol: node.systemImage ?? "gearshape", color: color, size: 24)
            Text(node.title == "About Planner" ? "About" : node.title)
                .lineLimit(2)
        }
        #else
        HStack(spacing: compact ? 9 : 12) {
            DemoSettingsIcon(symbol: node.systemImage ?? "gearshape", color: color, size: compact ? 20 : (node.title == "Account" ? 44 : 29))
            if !compact, node.title == "Account" {
                VStack(alignment: .leading, spacing: 3) {
                    Text(preferences.displayName).font(.headline)
                    Text("Account & iCloud").font(.subheadline).foregroundStyle(.secondary)
                }
            } else {
                Text(node.title)
            }
            if !compact, node.title != "Account", let detail {
                Spacer(minLength: 12)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, verticalPadding)
        #endif
    }

    private var verticalPadding: CGFloat {
        #if os(iOS)
        0
        #else
        compact ? 2 : 4
        #endif
    }

    private var color: Color {
        DemoSettingsIcon.color(for: node.systemImage ?? "gearshape")
    }

    private var detail: String? {
        switch node.title {
        case "Account": preferences.displayName
        case "Planning": preferences.defaultList
        case "Focus": "\(preferences.focusMinutes) min"
        case "Sync & Storage": preferences.syncEnabled ? "On" : "Off"
        case "Appearance": preferences.theme
        case "Reminders": preferences.notificationsEnabled ? "On" : "Off"
        default: nil
        }
    }
}

private struct DemoReducesAnimationsKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var demoReducesAnimations: Bool {
        get { self[DemoReducesAnimationsKey.self] }
        set { self[DemoReducesAnimationsKey.self] = newValue }
    }
}

#Preview {
    AppSettingsDemo(preferences: AppSettingsPreferences())
}
