import Observation
import SwiftUI
import XCTest
@testable import SettingsKit

@MainActor
final class SettingsIncrementalIndexTests: XCTestCase {
    func testDisplayOnlyNetworkListChangesDoNotRefreshIndex() async throws {
        let model = NearbyNetworks()
        let counts = BranchCounts()
        let store = SettingsIndexStore()
        store.setContent(SettingsPage("Wi-Fi") {
            let _ = counts.record("wifi")
            Text("Enabled").indexed("Wi-Fi Enabled")
            NearbyNetworkRows(model: model)
        })
        let page = try XCTUnwrap(store.snapshot.nodes.first)
        XCTAssertEqual(page.children?.map(\.title), ["Wi-Fi Enabled"])
        let published = expectation(description: "Display-only data must not publish an index")
        published.isInverted = true
        withObservationTracking {
            _ = store.snapshot
        } onChange: {
            published.fulfill()
        }
        model.names = ["Home", "Guest"]
        model.names = ["Guest"]
        await fulfillment(of: [published], timeout: 0.05)
        XCTAssertEqual(counts.values["wifi"], 1)
        XCTAssertTrue(DefaultSettingsSearch().search(nodes: store.snapshot.nodes, query: "Guest").isEmpty)
        XCTAssertEqual(DefaultSettingsSearch().search(nodes: store.snapshot.nodes, query: "Wi-Fi").first?.entry.id, page.id)
    }

    func testBuiltInPageBuildersTrackTheirOwnDependencies() async throws {
        let left = BranchModel("Left")
        let right = BranchModel("Right")
        let counts = BranchCounts()
        let store = SettingsIndexStore()
        store.setContent(SettingsContentGroup([
            SettingsPage("Left") {
                let _ = counts.record("left")
                Text("Value").indexed(left.title, tags: left.terms)
            },
            SettingsPage("Right") {
                let _ = counts.record("right")
                Text("Value").indexed(right.title, tags: right.terms)
            }
        ]))
        XCTAssertEqual(counts.values, ["left": 1, "right": 1])
        left.title = "Updated"
        left.terms = ["changed"]
        await eventually { store.snapshot.nodes.first?.children?.first?.title == "Updated" }
        XCTAssertEqual(counts.values, ["left": 2, "right": 1])
        XCTAssertEqual(store.snapshot.nodes.first?.children?.first?.tags, ["changed"])
        XCTAssertEqual(store.snapshot.nodes.last?.children?.first?.title, "Right")
    }

    func testCustomSemanticHooksRemainIndependentAndKeepTheirLayoutContract() async throws {
        let left = BranchModel("Left")
        let right = BranchModel("Right")
        let counts = BranchCounts()
        let store = SettingsIndexStore()
        store.setContent(SettingsContentGroup([
            SemanticCard(model: left, key: "left", counts: counts),
            SemanticCard(model: right, key: "right", counts: counts)
        ]))
        let leftPage = try XCTUnwrap(store.snapshot.nodes.first)
        XCTAssertEqual(leftPage.asGroupConfiguration(registry: store.registry).footer, "Custom footer")
        XCTAssertNotNil(store.registry.view(for: leftPage.id))
        XCTAssertEqual(counts.values, ["left": 1, "right": 1])

        left.title = "Renamed"
        await eventually { store.snapshot.nodes.first?.title == "Renamed" }
        XCTAssertEqual(counts.values, ["left": 2, "right": 1])
        XCTAssertEqual(store.snapshot.nodes.first?.id, leftPage.id)
        XCTAssertNotNil(store.registry.view(for: leftPage.id))
        XCTAssertEqual(store.registry.footer(for: leftPage.id), "Custom footer")
    }

    func testForEachOnlyReevaluatesChangedElementAndUpdatesAncestorMetadata() async throws {
        let rows = (0..<100).map { BranchModel("Row \($0)") }
        let counts = BranchCounts()
        let store = SettingsIndexStore()
        store.setContent(SettingsPage("Rows") {
            ForEach(rows) { row in
                let _ = counts.record(row.id.uuidString)
                Text("Value").indexed(row.title, tags: row.terms, id: row.id.uuidString)
            }
        })
        XCTAssertEqual(counts.values.values.reduce(0, +), 100)
        let page = try XCTUnwrap(store.snapshot.nodes.first)
        let oldItem = try XCTUnwrap(page.children?[42])
        rows[42].title = "Changed row"
        await eventually { store.snapshot.nodes.first?.children?[42].title == "Changed row" }
        XCTAssertEqual(counts.values.values.reduce(0, +), 101)
        XCTAssertEqual(store.snapshot.nodes.first?.children?[42].id, oldItem.id)
        XCTAssertEqual(store.registry.children(for: page.id)?[42].title, "Changed row")
        XCTAssertNotNil(store.registry.view(for: oldItem.id))
    }

    func testExclusionsAndSearchMetadataSurviveIncrementalChildren() async throws {
        let row = BranchModel("Before")
        let store = SettingsIndexStore()
        store.setContent(SettingsPage("Hidden") {
            SemanticCard(model: row, key: "card", counts: BranchCounts())
        }.settingsSearchEntry(title: "Hidden Search Title", terms: ["outer"])
            .unindexed())
        row.title = "After"
        await eventually { store.snapshot.nodes.first?.children?.first?.title == "After" }
        let root = try XCTUnwrap(store.snapshot.nodes.first)
        XCTAssertEqual(root.searchTitle, "Hidden Search Title")
        XCTAssertEqual(root.searchMetadata.terms, ["outer"])
        XCTAssertFalse(root.isIncludedInSearch)
        XCTAssertFalse(try XCTUnwrap(root.children?.first).isIncludedInSearch)
        XCTAssertFalse(try XCTUnwrap(store.registry.children(for: root.id)?.first).isIncludedInSearch)
        XCTAssertTrue(DefaultSettingsSearch().search(nodes: store.snapshot.nodes, query: "After").isEmpty)
        XCTAssertNotNil(store.registry.view(for: root.id))
    }

    func testRemovedBranchCannotReappearFromQueuedObservation() async throws {
        let model = ConditionalBranchModel()
        let store = SettingsIndexStore()
        store.setContainer(ConditionalBranchContainer(model: model))
        let page = try XCTUnwrap(store.snapshot.nodes.first)
        let item = try XCTUnwrap(page.children?.first)
        model.isVisible = false
        model.child.title = "Obsolete update"
        await eventually { store.snapshot.nodes.isEmpty }
        // Give obsolete notifications a chance to run after the parent removal.
        for _ in 0..<5 { await Task.yield() }
        XCTAssertTrue(store.snapshot.nodes.isEmpty)
        XCTAssertNil(store.registry.view(for: page.id))
        XCTAssertNil(store.registry.view(for: item.id))

        model.isVisible = true
        await eventually { store.snapshot.nodes.first?.children?.first?.title == "Obsolete update" }
        XCTAssertNotNil(store.registry.view(for: item.id))
    }

    func testObservationRearmsAndFollowsConditionalDependencies() async throws {
        let model = ConditionalBranchModel()
        let store = SettingsIndexStore()
        let counts = BranchCounts()
        store.setContent(ConditionalSemanticContent(model: model, counts: counts))
        XCTAssertEqual(store.snapshot.nodes.first?.title, "Primary")
        model.useAlternate = true
        await eventually { store.snapshot.nodes.first?.title == "Alternate" }
        let afterSwitch = counts.values["conditional"]
        model.primary = "Unused"
        for _ in 0..<5 { await Task.yield() }
        XCTAssertEqual(counts.values["conditional"], afterSwitch)
        model.alternate = "Next"
        await eventually { store.snapshot.nodes.first?.title == "Next" }
        model.alternate = "Again"
        await eventually { store.snapshot.nodes.first?.title == "Again" }
        XCTAssertEqual(counts.values["conditional"], (afterSwitch ?? 0) + 2)
    }

    func testStoresDoNotShareBranchesOrRegistrations() async throws {
        let model = BranchModel("Shared")
        let first = SettingsIndexStore()
        let second = SettingsIndexStore()
        let firstCounts = BranchCounts()
        let secondCounts = BranchCounts()
        first.setContent(SemanticCard(model: model, key: "same", counts: firstCounts))
        second.setContent(SemanticCard(model: model, key: "same", counts: secondCounts))
        model.title = "Updated"
        await eventually { first.snapshot.nodes.first?.title == "Updated" && second.snapshot.nodes.first?.title == "Updated" }
        let id = try XCTUnwrap(first.snapshot.nodes.first?.id)
        first.setContent(EmptySettingsContent())
        XCTAssertNil(first.registry.view(for: id))
        XCTAssertNotNil(second.registry.view(for: id))
        XCTAssertEqual(firstCounts.values["same"], 2)
        XCTAssertEqual(secondCounts.values["same"], 2)
    }

    func testDiscardedStoresAndRemovedContributionsReleaseTheirModels() {
        weak var releasedStore: SettingsIndexStore?
        weak var releasedRegistry: SettingsNodeViewRegistry?
        let model = BranchModel("Pending")
        autoreleasepool {
            let store = SettingsIndexStore()
            releasedStore = store
            releasedRegistry = store.registry
            store.setContent(SemanticCard(model: model, key: "pending", counts: BranchCounts()))
            model.title = "Queued"
        }
        XCTAssertNil(releasedStore)
        XCTAssertNil(releasedRegistry)

        let store = SettingsIndexStore()
        weak var removedModel: BranchModel?
        autoreleasepool {
            let removed = BranchModel("Removed")
            removedModel = removed
            store.setContent(SemanticCard(model: removed, key: "removed", counts: BranchCounts()))
            store.setContent(EmptySettingsContent())
        }
        XCTAssertNil(removedModel)
    }

    private func eventually(_ condition: () -> Bool, file: StaticString = #filePath, line: UInt = #line) async {
        for _ in 0..<100 {
            if condition() { return }
            try? await Task.sleep(for: .milliseconds(10))
        }
        XCTFail("Incremental index did not reach expected state", file: file, line: line)
    }
}

@MainActor @Observable
private final class BranchModel: Identifiable {
    let id = UUID()
    var title: String
    var terms = ["term"]
    init(_ title: String) { self.title = title }
}

@MainActor
private final class BranchCounts {
    var values: [String: Int] = [:]
    func record(_ key: String) { values[key, default: 0] += 1 }
}

/// The visible body deliberately differs from the semantic declaration.
private struct SemanticCard: SettingsContent {
    let model: BranchModel
    let key: String
    let counts: BranchCounts
    var body: some View { VStack { Text("Custom layout") } }
    func makeNodes(in scope: SettingsContentScope) -> [SettingsNode] {
        counts.record(key)
        return SettingsSection(model.title, footer: "Custom footer") {
            Text("Value").indexed("Control", tags: model.terms)
        }.settingsID(key).makeNodes(in: scope)
    }
}

@MainActor @Observable
private final class ConditionalBranchModel {
    var isVisible = true
    let child = BranchModel("Child")
    var useAlternate = false
    var primary = "Primary"
    var alternate = "Alternate"
}

private struct ConditionalBranchContainer: SettingsContainer {
    let model: ConditionalBranchModel
    var body: some View { EmptyView() }
    var settingsBody: some SettingsContent {
        if model.isVisible {
            SettingsPage("Page") {
                Text("Value").indexed(model.child.title, tags: [], id: "child")
            }
        }
    }
}

private struct ConditionalSemanticContent: SettingsContent {
    let model: ConditionalBranchModel
    let counts: BranchCounts
    var body: some View { EmptyView() }
    func makeNodes(in scope: SettingsContentScope) -> [SettingsNode] {
        counts.record("conditional")
        return Text("Value").indexed(model.useAlternate ? model.alternate : model.primary).makeNodes(in: scope)
    }
}

@MainActor @Observable
private final class NearbyNetworks {
    var names: [String] = []
}

private struct NearbyNetworkRows: View {
    let model: NearbyNetworks
    var body: some View {
        ForEach(model.names, id: \.self) { Text($0) }
    }
}
