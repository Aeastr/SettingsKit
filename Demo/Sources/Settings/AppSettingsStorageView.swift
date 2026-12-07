import SwiftUI
import SettingsKit

/// Adapts an app-owned editor's field descriptors to SettingsKit search metadata.
struct AppSettingsStorageView: SettingsContent {
    let fields: [StorageSettingsField]

    init(keepOffline: Binding<Bool>, offlineFieldID: UUID) {
        fields = [StorageSettingsField(
            id: offlineFieldID,
            label: "Keep Available Offline",
            searchTitle: "Keep Available Offline",
            keywords: ["download", "storage", "without internet"],
            isOn: keepOffline
        )]
    }

    var body: some View {
        WorkspaceStorageEditor(fields: fields)
    }

    // Report the editor's descriptors directly; no hidden settings declarations
    // or traversal of the editor's SwiftUI body is involved.
    func makeNodes(in scope: SettingsContentScope) -> [SettingsNode] {
        searchNodes
    }

    func makeNodes() -> [SettingsNode] {
        searchNodes
    }

    private var searchNodes: [SettingsNode] {
        fields.map { field in
            .item(id: field.id, title: field.searchTitle,
                  tags: field.keywords, searchable: true)
        }
    }
}

/// An app-defined schema, independent of SettingsKit. The model supplies IDs
/// that remain stable across declarations and distinct across editor instances.
struct StorageSettingsField: Identifiable {
    let id: UUID
    let label: String
    let searchTitle: String
    let keywords: [String]
    let isOn: Binding<Bool>
}

/// An ordinary SwiftUI editor that could also be used outside settings.
private struct WorkspaceStorageEditor: View {
    let fields: [StorageSettingsField]

    var body: some View {
        Section("Workspace") {
            LabeledContent("Documents", value: "24")
        }

        ForEach(fields) { field in
            Section {
                Toggle(field.label, isOn: field.isOn)
                    // The search node and visible field share this model-owned ID.
                    .id(field.id)
            } footer: {
                Text(field.isOn.wrappedValue
                     ? "Documents are available without an internet connection."
                     : "An internet connection is required to access documents.")
            }
        }
    }
}
