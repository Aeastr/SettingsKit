#if os(macOS)
import SwiftUI
import SettingsKit

/// The native macOS preferences tab bar uses the same pages as the sidebar window.
struct AppSettingsTabs: View {
    let context: SettingsPresentationContext

    private var pages: [SettingsNode] {
        context.nodes.flatMap { $0.children ?? [] }.filter { $0.kind == .page }
    }

    var body: some View {
        TabView(selection: selection) {
            ForEach(pages) { node in
                Group {
                    if context.selectedGroup.wrappedValue?.id == node.id,
                       let page = context.groupConfiguration(for: node) {
                        AppSettingsTabPage(page: page, context: context)
                            .id(page.id)
                    } else {
                        Color.clear
                    }
                }
                .tabItem {
                    Label(node.title == "About This Example" ? "About" : node.title,
                          systemImage: node.systemImage ?? "gearshape")
                }
                .tag(Optional(node.id))
            }
        }
        .task(id: pages.map(\.id)) {
            guard !pages.contains(where: { $0.id == context.selectedGroup.wrappedValue?.id }),
                  let first = pages.first(where: { $0.title == "General" }) ?? pages.first
            else { return }
            context.open(SettingsDestination(pageIDs: [first.id]), style: .split)
        }
    }

    private var selection: Binding<UUID?> {
        Binding {
            context.selectedGroup.wrappedValue?.id
        } set: { id in
            guard let id, id != context.selectedGroup.wrappedValue?.id else { return }
            // The first route page selects a tab; remaining pages use its stack.
            context.open(SettingsDestination(pageIDs: [id]), style: .split)
        }
    }
}

private struct AppSettingsTabPage: View {
    let page: SettingsGroupConfiguration
    let context: SettingsPresentationContext

    var body: some View {
        NavigationStack(path: context.navigationPath) {
            AppSettingsTabContent(page: page)
                .navigationDestination(for: SettingsGroupConfiguration.self) { nested in
                    AppSettingsTabContent(page: nested)
                }
        }
    }
}

private struct AppSettingsTabContent: View {
    let page: SettingsGroupConfiguration

    var body: some View {
        Form { page.content }
            .formStyle(.grouped)
            .navigationTitle(page.title)
            .settingsNavigationControls()
    }
}
#endif
