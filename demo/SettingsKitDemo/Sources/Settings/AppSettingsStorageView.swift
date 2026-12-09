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
        PlannerStorageEditor(fields: fields)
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
private struct PlannerStorageEditor: View {
    let fields: [StorageSettingsField]

    var body: some View {
        Section("On This Device") {
            LabeledContent("Lists", value: "3")
            LabeledContent("Tasks", value: "128")
            LabeledContent("Completed", value: "86")
            LabeledContent("Storage Used", value: "2.4 MB")
        }

        ForEach(fields) { field in
            Section {
                Toggle(field.label, isOn: field.isOn)
                    // The search node and visible field share this model-owned ID.
                    .id(field.id)
            } footer: {
                Text(field.isOn.wrappedValue
                     ? "Your tasks are available without an internet connection."
                     : "An internet connection is required to access your tasks.")
            }
        }
    }
}
