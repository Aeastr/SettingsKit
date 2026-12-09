import AppKit
import SwiftUI

@main
struct SystemSettingsReplicaApp: App {
    @State private var model = ReplicaModel()

    var body: some Scene {
        WindowGroup("System Settings Demo") {
            ReplicaWindow(model: model)
                .frame(minWidth: 680, minHeight: 508)
        }
        .defaultSize(width: 740, height: 761)
        .windowToolbarStyle(.unified)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About System Settings Demo") {
                    NSApp.orderFrontStandardAboutPanel(options: [.applicationName: "System Settings Demo", .credits: NSAttributedString(string: "A SettingsKit example. Settings affect this demo. All account and device information is fictional.")])
                }
            }
            CommandGroup(after: .appSettings) {
                Button("Reset Demo Settings") { model.reset() }.keyboardShortcut("r", modifiers: [.command, .shift])
            }
            CommandGroup(after: .toolbar) {
                Button("Back") { model.back() }.keyboardShortcut("[", modifiers: .command).disabled(!model.canBack)
                Button("Forward") { model.forward() }.keyboardShortcut("]", modifiers: .command).disabled(!model.canForward)
            }
        }
    }
}
