import Observation
import SwiftUI

/// Built-in composition exposes its children without recursively indexing them.
/// Opaque custom conformances continue to own their makeNodes(in:) semantics.
@MainActor
protocol SettingsIndexPartitioning {
    func makeIndexPlan(in scope: SettingsContentScope) -> SettingsIndexPlan
}

@MainActor
struct SettingsIndexPlan {
    typealias Builder = (SettingsNodeViewRegistry) -> SettingsIndexPlan
    let children: [Builder]
    let reduce: ([[SettingsNode]], SettingsNodeViewRegistry) -> [SettingsNode]
    var rootContent: AnyView?

    init(children: [Builder] = [],
         reduce: @escaping ([[SettingsNode]], SettingsNodeViewRegistry) -> [SettingsNode]) {
        self.children = children
        self.reduce = reduce
    }
}

@MainActor
func settingsIndexPlan(for content: some SettingsContent, in scope: SettingsContentScope) -> SettingsIndexPlan {
    if let partitioned = content as? any SettingsIndexPartitioning {
        return partitioned.makeIndexPlan(in: scope)
    }
    // Calling the customization hook is essential: a custom SwiftUI body can
    // render a different layout from the semantic hierarchy returned here.
    let nodes = content.makeNodes(in: scope)
    let result = scope.isIncludedInSearch ? nodes : nodes.map { $0.excludedFromIndex(in: scope.registry) }
    return SettingsIndexPlan { _, _ in result }
}

extension SettingsNode {
    func excludedFromIndex(in registry: SettingsNodeViewRegistry) -> SettingsNode {
        switch self {
        case .group(let id, let title, let image, let tags, let presentation, let children, _, let search):
            let excluded = children.map { $0.excludedFromIndex(in: registry) }
            registry.registerChildren(excluded, for: id)
            return .group(id: id, title: title, systemImage: image, tags: tags,
                          presentation: presentation, children: excluded, searchable: false, search: search)
        case .item(let id, let title, let tags, _, let search):
            return .item(id: id, title: title, tags: tags, searchable: false, search: search)
        }
    }
}

/// A snapshot is deliberately not Equatable: SettingsNode equality represents
/// identity, and cannot detect changed titles, terms, or descendants.
struct SettingsIndexSnapshot {
    var nodes: [SettingsNode] = []
    var rootContent = AnyView(EmptyView())
}

@MainActor
private final class SettingsIndexBranch {
    let id = UUID()
    weak var parent: SettingsIndexBranch?
    var build: SettingsIndexPlan.Builder
    var plan: SettingsIndexPlan?
    var registry = SettingsNodeViewRegistry()
    var children: [SettingsIndexBranch] = []
    var nodes: [SettingsNode] = []
    var generation = UUID()
    var isActive = true

    init(parent: SettingsIndexBranch? = nil, build: @escaping SettingsIndexPlan.Builder) {
        self.parent = parent
        self.build = build
    }
}

/// Observes each declaration branch independently. Child evaluation happens
/// after its parent's observation scope closes, so dependencies do not leak up.
@MainActor @Observable
final class SettingsIndexStore {
    private(set) var snapshot = SettingsIndexSnapshot()
    let registry = SettingsNodeViewRegistry()
    @ObservationIgnored private var root: SettingsIndexBranch?
    @ObservationIgnored private var pending: [UUID: SettingsIndexBranch] = [:]
    @ObservationIgnored private var flushTask: Task<Void, Never>?

    func setContainer(_ container: some SettingsContainer) {
        replaceRoot { registry in
            let content = container.settingsBody
            var plan = settingsIndexPlan(for: content, in: SettingsContentScope(registry: registry))
            plan.rootContent = AnyView(content)
            return plan
        }
    }

    /// Also used by focused tests to exercise the same engine without mounting UI.
    func setContent(_ content: some SettingsContent) {
        replaceRoot { registry in
            var plan = settingsIndexPlan(for: content, in: SettingsContentScope(registry: registry))
            plan.rootContent = AnyView(content)
            return plan
        }
    }

    private func replaceRoot(_ build: @escaping SettingsIndexPlan.Builder) {
        flushTask?.cancel()
        flushTask = nil
        pending.removeAll()
        if let root { remove(root) }
        let next = SettingsIndexBranch(build: build)
        root = next
        rebuild(next)
        publish()
    }

    private func rebuild(_ branch: SettingsIndexBranch) {
        for child in branch.children { remove(child) }
        branch.children.removeAll()
        registry.remove(branch.registry)
        let local = SettingsNodeViewRegistry()
        branch.registry = local
        let generation = UUID()
        branch.generation = generation
        let invalidate: @MainActor @Sendable () -> Void = { [weak self, weak branch] in
            guard let self, let branch, branch.isActive,
                  branch.generation == generation else { return }
            self.enqueue(branch)
        }
        let plan = withObservationTracking {
            branch.build(local)
        } onChange: {
            // Observation reports willSet. Only queue work here; evaluating
            // new values waits until after the setter. Background model writes
            // hop to the main actor before touching the index graph.
            if Thread.isMainThread {
                MainActor.assumeIsolated { invalidate() }
            } else {
                Task { @MainActor in invalidate() }
            }
        }
        branch.plan = plan
        branch.children = plan.children.map { SettingsIndexBranch(parent: branch, build: $0) }
        // Separate tracking scopes are what make a child-only change local.
        for child in branch.children { rebuild(child) }
        reduce(branch)
    }

    private func reduce(_ branch: SettingsIndexBranch) {
        guard let plan = branch.plan else { return }
        registry.remove(branch.registry)
        branch.nodes = plan.reduce(branch.children.map(\.nodes), branch.registry)
        registry.merge(branch.registry)
    }

    private func remove(_ branch: SettingsIndexBranch) {
        branch.isActive = false
        for child in branch.children { remove(child) }
        registry.remove(branch.registry)
        pending[branch.id] = nil
    }

    private func enqueue(_ branch: SettingsIndexBranch) {
        pending[branch.id] = branch
        guard flushTask == nil else { return }
        flushTask = Task { @MainActor [weak self] in
            await Task.yield()
            guard !Task.isCancelled, let self else { return }
            self.flushPendingChanges()
        }
    }

    /// Internal synchronous drain makes dependency tests and benchmarks measure
    /// indexing rather than run-loop latency. Apps never need a refresh method.
    func flushPendingChanges() {
        flushTask?.cancel()
        flushTask = nil
        let dirty = pending
        pending.removeAll()
        var affectedAncestors: [UUID: SettingsIndexBranch] = [:]
        for branch in dirty.values where branch.isActive {
            var ancestor = branch.parent
            var ancestorIsDirty = false
            while let current = ancestor {
                if dirty[current.id] != nil { ancestorIsDirty = true; break }
                ancestor = current.parent
            }
            guard !ancestorIsDirty else { continue }
            rebuild(branch)
            ancestor = branch.parent
            while let current = ancestor {
                affectedAncestors[current.id] = current
                ancestor = current.parent
            }
        }
        // Multiple changed siblings share ancestor work in the same batch.
        func depth(_ branch: SettingsIndexBranch) -> Int {
            var value = 0
            var ancestor = branch.parent
            while let current = ancestor { value += 1; ancestor = current.parent }
            return value
        }
        for branch in affectedAncestors.values.sorted(by: { depth($0) > depth($1) }) {
            reduce(branch)
        }
        publish()
    }

    private func publish() {
        guard let root else { return }
        snapshot = SettingsIndexSnapshot(nodes: root.nodes, rootContent: root.plan?.rootContent ?? snapshot.rootContent)
    }
}
