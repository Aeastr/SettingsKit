import SwiftUI
import AppKit

struct ReplicaWindow: View {
    @Bindable var model: ReplicaModel
    @Environment(\.colorScheme) private var colorScheme
    private let breaks: Set<String> = ["Wi-Fi", "General", "Notifications", "Lock Screen", "Game Center", "Keyboard"]

    var body: some View {
        NavigationSplitView {
            sidebar
                .toolbar(removing: .sidebarToggle)
                .navigationSplitViewColumnWidth(min: 232, ideal: 232, max: 232)
        } detail: {
            ReplicaPageView(model: model, page: model.current)
                .id(model.current.id)
            .navigationTitle(model.current.title == "General" ? "" : model.current.title)
            .toolbar {
                ToolbarItemGroup(placement: .navigation) {
                    Button { model.back() } label: { Label("Back", systemImage: "chevron.left") }.disabled(!model.canBack)
                    Button { model.forward() } label: { Label("Forward", systemImage: "chevron.right") }.disabled(!model.canForward)
                }
            }
        }
        .toolbar(removing: .sidebarToggle)
        .toolbarBackground(.hidden, for: .windowToolbar)
        .preferredColorScheme(model.colorScheme)
        .sheet(item: $model.sheet) { page in
            if page.id.hasPrefix("wifi/") {
                WifiDetailsSheet(model: model, name: page.title)
            } else {
            VStack(alignment: .leading, spacing: 0) {
                Text(page.title).font(.headline).padding(20)
                Divider()
                ReplicaPageView(model: model, page: page)
                Divider()
                HStack { Spacer(); Button("Done") { model.sheet = nil }.keyboardShortcut(.defaultAction) }.padding(16)
            }.buttonStyle(.bordered).controlSize(.regular).frame(width: 470, height: 480)
            }
        }
        .sheet(isPresented: Binding(get: { !model.pendingNetwork.isEmpty }, set: { if !$0 { model.pendingNetwork = "" } })) {
            VStack(alignment: .leading, spacing: 14) {
                ReplicaIcon(symbol: "wifi", color: .blue, size: 48)
                Text("Enter the password for “\(model.pendingNetwork)”.").font(.headline)
                SecureField("Password", text: $model.networkPassword).textFieldStyle(.roundedBorder)
                if !model.networkError.isEmpty { Text(model.networkError).foregroundStyle(.red) }
                HStack { Spacer(); Button("Cancel") { model.pendingNetwork = "" }.keyboardShortcut(.cancelAction)
                    Button("Join") { model.joinPendingNetwork() }.keyboardShortcut(.defaultAction) }
            }.buttonStyle(.bordered).controlSize(.regular).padding(24).frame(width: 370)
        }
        .alert("System Settings Demo", isPresented: Binding(get: { !model.message.isEmpty }, set: { if !$0 { model.message = "" } })) {
            Button("OK") { model.message = "" }
        } message: { Text(model.message) }
        .background {
            Group {
                Button("Back") { model.back() }.keyboardShortcut("[", modifiers: .command)
                Button("Forward") { model.forward() }.keyboardShortcut("]", modifiers: .command)
            }.hidden()
        }
    }

    private var sidebar: some View {
        List(selection: sidebarSelection) {
            if model.query.isEmpty {
                ForEach(Array(sidebarSections.enumerated()), id: \.offset) { sectionIndex, pages in
                    Section {
                        ForEach(pages) { page in
                            sidebarLabel(page).tag(page.id)
                        }
                        if sectionIndex == 0 {
                            Button { model.open("general-software-update") } label: {
                                HStack {
                                    Text("Software Update Available")
                                    Spacer(minLength: 0)
                                    Text("1").font(.caption).foregroundStyle(.white)
                                        .frame(width: 18, height: 18).background(.red, in: Circle())
                                }
                            }.buttonStyle(.plain)
                            Button { model.open("general-applecare-warranty") } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Eligible to Add AppleCare")
                                    Text("36 days left to protect your MacBook Air.").foregroundStyle(.secondary)
                                }
                            }.buttonStyle(.plain)
                        }
                    }
                }
            } else {
                ForEach(Array(model.searchResults.enumerated()), id: \.offset) { _, result in
                    Button {
                        model.open(result.0.id)
                        model.query = ""
                    } label: {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(result.1)
                                Text(result.0.title).font(.caption).foregroundStyle(.secondary)
                            }
                        } icon: {
                            ReplicaIcon(symbol: result.0.symbol, title: result.0.title,
                                        color: iconColor(result.0.title), size: 20)
                        }
                    }.buttonStyle(.plain)
                }
                if model.searchResults.isEmpty { Text("No Results").foregroundStyle(.secondary) }
            }
        }
        .listStyle(.sidebar)
        .tint(model.accent)
        .searchable(text: $model.query, placement: .sidebar, prompt: "Search")
    }

    private var sidebarSelection: Binding<String?> {
        Binding {
            model.sidebarPages.first { $0.title == model.rootTitle }?.id
        } set: { id in
            if let id { model.open(id) }
        }
    }

    private var sidebarSections: [[ReplicaPage]] {
        var sections: [[ReplicaPage]] = []
        for page in model.sidebarPages {
            if sections.isEmpty || breaks.contains(page.title) { sections.append([]) }
            sections[sections.count - 1].append(page)
        }
        return sections
    }

    @ViewBuilder
    private func sidebarLabel(_ page: ReplicaPage) -> some View {
        if page.id == "apple-account" {
            HStack(spacing: 8) {
                Image(systemName: "person.crop.circle.fill")
                    .resizable().frame(width: 38, height: 38).foregroundStyle(.gray)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Alex Morgan").fontWeight(.semibold)
                    Text("Apple Account").foregroundStyle(.secondary)
                }
            }.padding(.vertical, 6)
        } else {
            Label {
                Text(page.title)
            } icon: {
                ReplicaIcon(symbol: page.symbol, title: page.title,
                            color: iconColor(page.title), size: 20)
            }
        }
    }

}

struct ReplicaIcon: View {
    let symbol: String
    var title: String? = nil
    var color: Color = .blue
    var size: CGFloat = 24
    var body: some View {
        Group {
            if let native = SystemSettingsIcons.image(for: title) {
                Image(nsImage: native).resizable().interpolation(.high)
                    .frame(width: size * 1.25, height: size * 1.25)
                    .frame(width: size, height: size).clipped()
            } else {
        Image(systemName: symbol == "bluetooth" ? "antenna.radiowaves.left.and.right" : symbol == "siri" ? "sparkles" : symbol)
            .font(.system(size: size * 0.68, weight: .medium))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(color.gradient, in: RoundedRectangle(cornerRadius: size * 0.23))
            .overlay(RoundedRectangle(cornerRadius: size * 0.23).strokeBorder(.white.opacity(0.18), lineWidth: 0.5))
            }
        }

            .accessibilityHidden(true)
    }
}

func iconColor(_ title: String) -> Color {
    switch title {
    case "Battery", "FaceTime": .green
    case "Notifications", "Sound", "Wallet & Apple Pay": .red
    case "Focus", "Screen Time": .purple
    case "General", "Keyboard", "Trackpad", "Users & Groups", "Game Controllers", "Printers & Scanners", "Menu Bar", "Desktop & Dock": .gray
    case "Appearance": .black
    case "Game Center", "Siri": .indigo
    case "Lock Screen": .teal
    default: .blue
    }
}

/// Read the current Mac's settings icons at runtime, retaining SF Symbol fallbacks.
/// The demo bundles only SettingsKit's own app icon.
@MainActor
private enum SystemSettingsIcons {
    static var cache: [String: NSImage] = [:]
    static let extensions = [
        "Family": "FamilySettings", "Wi-Fi": "Wi-Fi", "Bluetooth": "Bluetooth", "Network": "Network", "VPN": "Network",
        "Battery": "PowerPreferences", "General": "GeneralSettings", "Accessibility": "AccessibilitySettingsExtension",
        "Appearance": "Appearance", "Desktop & Dock": "DesktopSettings", "Displays": "DisplaysExt", "Menu Bar": "ControlCenterSettings",
        "Siri": "SiriPreferenceExtension", "Spotlight": "SpotlightPreferenceExtension", "Wallpaper": "Wallpaper", "Notifications": "NotificationsSettings",
        "Sound": "Sound", "Focus": "FocusSettingsExtension", "Screen Time": "ScreenTimePreferencesExtension", "Lock Screen": "LockScreen",
        "Privacy & Security": "SecurityPrivacyExtension", "Touch ID & Password": "Touch ID & Password", "Users & Groups": "UsersGroups",
        "Game Center": "GameCenterMacOSSettingsExtension", "iCloud": "AppleIDSettings", "Internet Accounts": "InternetAccountsSettingsExtension",
        "Wallet & Apple Pay": "WalletSettingsExtension", "Keyboard": "KeyboardSettings", "Trackpad": "TrackpadExtension", "Game Controllers": "GameControllerMacSettings",
        "Printers & Scanners": "PrinterScannerSettings", "About": "AboutExtension", "Storage": "Storage", "AppleCare & Warranty": "CoverageSettings",
        "AirDrop & Continuity": "AirDropHandoffExtension", "Date & Time": "DateAndTime Extension", "Login Items & Extensions": "LoginItems",
        "Sharing": "Sharing", "Time Machine": "TimeMachineSettings", "Transfer or Reset": "TransferResetExtension"
    ]
    static func image(for title: String?) -> NSImage? {
        guard let title, let name = extensions[title] else { return nil }
        if let image = cache[title] { return image }
        let path = "/System/Library/ExtensionKit/Extensions/" + name + ".appex"
        guard FileManager.default.fileExists(atPath: path) else { return nil }
        let image = NSWorkspace.shared.icon(forFile: path)
        cache[title] = image
        return image
    }
}
