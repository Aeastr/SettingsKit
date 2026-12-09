import SwiftUI

extension SettingsNode {
    /// Resolves a group with the shared compatibility registry.
    @MainActor
    public func asGroupConfiguration() -> SettingsGroupConfiguration {
        asGroupConfiguration(registry: .shared)
    }

    @MainActor
    func asGroupConfiguration(registry: SettingsNodeViewRegistry) -> SettingsGroupConfiguration {
        guard case .group(let id, let title, let systemImage, _, let presentation, let children, _, _) = self else {
            fatalError("asGroupConfiguration() can only be called on group nodes")
        }

        return SettingsGroupConfiguration(
            id: id,
            title: title,
            systemImage: systemImage,
            footer: registry.footer(for: id),
            presentation: presentation,
            content: AnyView(
                RegisteredSettingsNodeContent(id: id, registry: registry)
            ),
            children: children
        )
    }
}

/// Resolves registry-backed destination content only after SwiftUI installs the destination in its navigation hierarchy.
///
/// A navigation link or selection can outlive its visible destination. Deferring
/// lookup keeps evaluation in the installed destination's observation and binding context.
struct RegisteredSettingsNodeContent: View {
    let id: UUID
    let registry: SettingsNodeViewRegistry

    @Environment(\.settingsDestinationViewRegistry) private var currentRegistry

    #if os(macOS) || os(iOS)
    @Environment(\.settingsPageVisit) private var recordVisit
    #endif

    @ViewBuilder
    var body: some View {
        if let content = (currentRegistry ?? registry).view(for: id) {
            content
                #if os(macOS) || os(iOS)
                .onAppear { recordVisit?(id) }
                #endif
        } else {
            Text("Content not available")
                .foregroundStyle(.secondary)
        }
    }
}
