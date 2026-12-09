import Foundation

/// Searches metadata at any depth and returns navigation data for app-owned UI.
/// Matching scope, result granularity, and selection behaviour are independent.
public struct DefaultSettingsSearch: SettingsSearch {
    public let scope: SettingsSearchScope
    public let results: SettingsSearchResultMode
    public let selection: SettingsSearchSelection
    public let rootTitle: String

    public init(scope: SettingsSearchScope = .all,
                results: SettingsSearchResultMode = .matches,
                selection: SettingsSearchSelection = .destination,
                rootTitle: String = "Settings") {
        self.scope = scope
        self.results = results
        self.selection = selection
        self.rootTitle = rootTitle
    }

    public func search(nodes: [SettingsNode], query: String) -> [SettingsSearchResult] {
        search(nodes: nodes, query: query, within: nil)
    }

    /// Limits matches to a page's descendants while retaining complete routes
    /// and breadcrumbs from the full index. Do not pass an isolated subtree.
    public func search(nodes: [SettingsNode], query: String, within pageID: UUID?) -> [SettingsSearchResult] {
        let query = normalized(query)
        guard !query.isEmpty else { return [] }
        var matches: [SettingsSearchMatch] = []
        var order = 0
        func visit(_ nodes: [SettingsNode], ancestors: [SettingsNode]) {
            for node in nodes {
                guard node.isIncludedInSearch else { continue }
                let index = order
                order += 1
                if node.isSearchable && (scope == .all || node.kind == .page)
                    && (pageID == nil || ancestors.contains { $0.id == pageID }) {
                    let score = score(node, ancestors: ancestors, query: query)
                    if score > 0 {
                        matches.append(SettingsSearchMatch(entry: node, ancestors: ancestors,
                                                           score: score, orderIndex: index))
                    }
                }
                visit(node.children ?? [], ancestors: ancestors + [node])
            }
        }
        visit(nodes, ancestors: [])
        matches.sort { $0.score == $1.score ? $0.orderIndex < $1.orderIndex : $0.score > $1.score }

        // Root controls also have a containing page, even though the root is not
        // an explicit node in the declaration. It has no navigation route.
        let root = SettingsNode.group(id: UUID(uuidString: "00000000-0000-0000-0000-000000000000")!,
                                      title: rootTitle, tags: [], presentation: .navigation, children: [])
        var grouped: [UUID: [SettingsSearchMatch]] = [:]
        var subjects: [UUID: (SettingsNode, [SettingsNode])] = [:]
        var orderedIDs: [UUID] = []
        for match in matches {
            let entry: SettingsNode
            let ancestors: [SettingsNode]
            if results == .pages && match.entry.kind != .page {
                entry = match.containingPage ?? root
                ancestors = match.ancestors.prefix { $0.id != entry.id }.map { $0 }
                // With no containing page, the result is the settings root.
                subjects[entry.id] = (entry, match.containingPage == nil ? [] : ancestors)
            } else {
                entry = match.entry
                ancestors = match.ancestors
                subjects[entry.id] = (entry, ancestors)
            }
            if grouped[entry.id] == nil { orderedIDs.append(entry.id) }
            grouped[entry.id, default: []].append(match)
        }
        return orderedIDs.compactMap { id in
            guard let (entry, ancestors) = subjects[id], let matches = grouped[id], let best = matches.first else { return nil }
            let policy = best.entry.searchMetadata.selection ?? selection
            let destination: SettingsDestination
            if results == .pages && policy == .destination && best.entry.searchMetadata.selection == nil {
                destination = id == root.id ? SettingsDestination(pageIDs: [])
                    : SettingsSearchMatch(entry: entry, ancestors: ancestors, score: best.score,
                                          orderIndex: best.orderIndex).destination()
            } else {
                destination = best.destination(for: policy)
            }
            return SettingsSearchResult(entry: entry, breadcrumbs: ancestors,
                                        destination: destination, matches: matches)
        }
    }

    private func normalized(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }.joined(separator: " ")
    }

    private func score(_ node: SettingsNode, ancestors: [SettingsNode], query: String) -> Int {
        let title = normalized(node.searchTitle)
        let compactQuery = query.replacingOccurrences(of: " ", with: "")
        let compactTitle = title.replacingOccurrences(of: " ", with: "")
        if compactTitle == compactQuery { return 1000 }
        var directScore = 0
        if compactTitle.hasPrefix(compactQuery) { directScore = 800 }
        else if compactTitle.contains(compactQuery) { directScore = 600 }
        let terms = (node.tags + node.searchMetadata.terms).map(normalized)
        if terms.contains(query) { directScore = max(directScore, 900) }
        else if terms.contains(where: { $0.hasPrefix(query) }) { directScore = max(directScore, 650) }
        else if terms.contains(where: { $0.contains(query) }) { directScore = max(directScore, 500) }
        if directScore > 0 { return directScore }

        // Every meaningful query word must be explained. Ancestors contribute
        // context, but cannot make all their descendants match on their own.
        let ignored: Set<String> = ["a", "an", "the", "to", "my", "please"]
        let words = query.split(separator: " ").map(String.init).filter { !ignored.contains($0) }
        guard !words.isEmpty else { return 0 }
        let ownWords = ([title] + terms).flatMap { $0.split(separator: " ").map(String.init) }
        let contextWords = ancestors.flatMap { [$0.searchTitle] + $0.tags + $0.searchMetadata.terms }
            .flatMap { normalized($0).split(separator: " ").map(String.init) }
        func contains(_ word: String, in candidates: [String]) -> Bool {
            candidates.contains { $0.hasPrefix(word) }
        }
        let ownCount = words.filter { contains($0, in: ownWords) }.count
        guard ownCount > 0, words.allSatisfy({ contains($0, in: ownWords + contextWords) }) else { return 0 }
        return 200 + 100 * ownCount / words.count
    }
}
