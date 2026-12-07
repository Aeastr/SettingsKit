import SwiftUI
import SettingsKit

/// Copy or replace this example to choose a search cell's visible context.
struct DemoSettingsSearchResults: View {
    let query: String
    let results: [SettingsSearchResult]
    let select: (SettingsSearchResult) -> Void

    var body: some View {
        if results.isEmpty {
            ContentUnavailableView.search(text: query)
        } else {
            ForEach(results) { result in
                Button { select(result) } label: {
                    DemoSettingsSearchLabel(result: result)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct DemoSettingsSearchLabel: View {
    let result: SettingsSearchResult

    var body: some View {
        HStack {
            Image(systemName: result.entry.systemImage ?? "slider.horizontal.3")
                .foregroundStyle(.secondary)
                .frame(width: 24)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(result.entry.searchTitle).foregroundStyle(.primary)
                let ancestors = result.breadcrumbs.filter { !$0.title.isEmpty }
                if !ancestors.isEmpty {
                    Text(ancestors.map(\.title).joined(separator: " › "))
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}

/// The command stays pending until the addressed page mounts. The same entry
/// can be selected repeatedly because each command has its own identity.
struct DemoSettingsReveal<Content: View>: View {
    let context: SettingsPresentationContext
    var pageID: UUID? = nil
    @ViewBuilder let content: Content

    var body: some View {
        ScrollViewReader { proxy in
            content.task(id: context.revealRequest?.id) {
                guard let request = context.revealRequest, request.pageID == pageID else { return }
                await Task.yield()
                guard !Task.isCancelled else { return }
                proxy.scrollTo(request.targetID, anchor: .center)
                context.completeReveal(request)
            }
        }
    }
}

struct DemoSettingsDestination: View {
    let group: SettingsGroupConfiguration
    let context: SettingsPresentationContext
    var style: SettingsNavigationStyle = .stack
    @State private var searchText = ""
    @State private var introductionVisible = false

    var body: some View {
        #if os(iOS)
        page
            .onPreferenceChange(DemoIntroductionVisibilityKey.self) { introductionVisible = $0 }
            // Keep nested destinations from changing the parent page's title.
            .transformPreference(DemoIntroductionVisibilityKey.self) { $0 = false }
            .modifier(SettingsIntroductionTitle(
                title: group.title,
                isVisible: !searchText.isEmpty || !introductionVisible
            ))
        #else
        page
        #endif
    }

    private var page: some View {
        DemoSettingsReveal(context: context, pageID: group.id) {
            Form {
                if searchText.isEmpty {
                    group.content
                } else {
                    DemoSettingsSearchResults(
                        query: searchText,
                        results: DefaultSettingsSearch().search(nodes: context.nodes, query: searchText, within: group.id)
                    ) { result in
                        searchText = ""
                        context.open(result.destination, style: style)
                    }
                }
            }
            #if os(macOS)
            // AppKit must not diff section headers into unsectioned result rows.
            .id(searchText.isEmpty)
            #endif
        }
        #if os(macOS)
        .formStyle(.grouped)
        #endif
        .navigationTitle(group.title)
        .settingsNavigationControls()
        #if !os(watchOS)
        .searchable(text: $searchText, prompt: "Search \(group.title)")
        #endif
        .onChange(of: context.revealRequest?.id) { _, _ in
            if context.revealRequest?.pageID == group.id { searchText = "" }
        }
    }
}
