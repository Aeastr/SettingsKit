import SwiftUI
import SettingsKit

/// Copy or replace this example to choose a search cell's visible context.
struct DemoSettingsSearchResults: View {
    let query: String
    let results: [SettingsSearchResult]
    var compact = false
    let select: (SettingsSearchResult) -> Void

    var body: some View {
        if results.isEmpty {
            ContentUnavailableView.search(text: query)
        } else {
            ForEach(results) { result in
                Button { select(result) } label: {
                    DemoSettingsSearchLabel(result: result, compact: compact)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

#if os(macOS) || os(iOS)
/// Shared rows for the macOS suggestion popover and iOS search content.
struct DemoSettingsRecentPages: View {
    let context: SettingsPresentationContext
    @Binding var query: String
    let style: SettingsNavigationStyle
    @Environment(\.dismissSearch) private var dismissSearch

    var body: some View {
        if query.isEmpty, !context.recentPages.isEmpty {
            Section("Recents") {
                ForEach(context.recentPages) { result in
                    Button {
                        if context.open(result.destination, style: style) {
                            query = ""
                            dismissSearch()
                        }
                    } label: {
                        DemoSettingsRecentPageLabel(node: result.entry)
                    }
                    #if os(iOS)
                    .buttonStyle(.plain)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 20))
                    #endif
                }
            }
        }
        #if os(iOS)
        if query.isEmpty, context.recentPages.isEmpty {
            ContentUnavailableView("No Recent Pages", systemImage: "clock",
                                   description: Text("Pages you visit will appear here."))
        }
        #endif
    }
}

private struct DemoSettingsRecentPageLabel: View {
    let node: SettingsNode

    var body: some View {
        #if os(macOS)
        label(iconSize: 20, spacing: 9)
            .padding(.vertical, 2)
        #else
        label(iconSize: 29, spacing: 12)
        #endif
    }

    private func label(iconSize: CGFloat, spacing: CGFloat) -> some View {
        HStack(spacing: spacing) {
            let symbol = node.systemImage ?? "gearshape"
            DemoSettingsIcon(symbol: symbol, color: DemoSettingsIcon.color(for: symbol), size: iconSize)
            Text(node.title)
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}
#endif

struct DemoSettingsSearchLabel: View {
    let result: SettingsSearchResult
    var compact = false

    var body: some View {
        HStack(spacing: compact ? 9 : 12) {
            DemoSettingsIcon(symbol: symbol, color: DemoSettingsIcon.color(for: symbol), size: iconSize)
            VStack(alignment: .leading, spacing: 4) {
                Text(result.entry.searchTitle).foregroundStyle(.primary)
                let ancestors = result.breadcrumbs.filter { !$0.title.isEmpty }
                if !ancestors.isEmpty {
                    Text(ancestors.map(\.title).joined(separator: " › "))
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
            if !compact {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.vertical, compact ? 2 : 4)
        .contentShape(Rectangle())
    }

    private var symbol: String {
        result.entry.systemImage
            ?? result.breadcrumbs.reversed().first(where: { $0.systemImage != nil })?.systemImage
            ?? "slider.horizontal.3"
    }

    private var iconSize: CGFloat {
        #if os(watchOS)
        24
        #else
        compact ? 20 : 29
        #endif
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
                DemoSettingsPageContent(group: group, context: context, style: style, query: $searchText)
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
        #if os(macOS)
        .searchSuggestions {
            DemoSettingsRecentPages(context: context, query: $searchText, style: style)
        }
        #endif
        #endif
        .onChange(of: context.revealRequest?.id) { _, _ in
            if context.revealRequest?.pageID == group.id { searchText = "" }
        }
    }
}


/// Reads search focus below the searchable modifier so iOS can replace the form.
private struct DemoSettingsPageContent: View {
    let group: SettingsGroupConfiguration
    let context: SettingsPresentationContext
    let style: SettingsNavigationStyle
    @Binding var query: String
    #if os(iOS)
    @Environment(\.isSearching) private var searchIsFocused
    #endif

    var body: some View {
        if !query.isEmpty {
            DemoSettingsSearchResults(
                query: query,
                results: DefaultSettingsSearch().search(nodes: context.nodes, query: query, within: group.id)
            ) { result in
                query = ""
                context.open(result.destination, style: style)
            }
        } else if showsRecentPages {
            #if os(iOS)
            DemoSettingsRecentPages(context: context, query: $query, style: style)
            #endif
        } else {
            group.content
        }
    }

    private var showsRecentPages: Bool {
        #if os(iOS)
        searchIsFocused && query.isEmpty
        #else
        false
        #endif
    }
}
