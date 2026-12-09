import SwiftUI
import XCTest
@testable import SettingsKit

final class SettingsPresentationTests: XCTestCase {
    @MainActor
    @SettingsContentBuilder
    private func untitledSections() -> some SettingsContent {
        SettingsSection {
            SettingsPage("Profile") { Text("Profile settings") }
        }
        SettingsSection(footer: "Applies to this device.") {
            SettingsPage("Appearance") { Text("Appearance settings") }
        }
    }

    @MainActor
    func testUntitledSectionsHaveDistinctStableIdentitiesAndRetainContent() throws {
        let registry = SettingsNodeViewRegistry()
        let scope = SettingsContentScope(registry: registry)
        let nodes = untitledSections().makeNodes(in: scope)
        let rebuilt = untitledSections().makeNodes(in: scope)

        XCTAssertEqual(nodes.count, 2)
        XCTAssertEqual(Set(nodes.map(\.id)).count, 2)
        XCTAssertEqual(nodes.map(\.id), rebuilt.map(\.id))
        XCTAssertTrue(nodes.allSatisfy { $0.title.isEmpty && $0.kind == .section })
        XCTAssertEqual(nodes[0].children?.map(\.title), ["Profile"])
        XCTAssertEqual(nodes[1].children?.map(\.title), ["Appearance"])
        XCTAssertEqual(registry.children(for: nodes[0].id)?.map(\.title), ["Profile"])
        XCTAssertEqual(registry.children(for: nodes[1].id)?.map(\.title), ["Appearance"])
        XCTAssertNil(nodes[0].asGroupConfiguration(registry: registry).footer)
        XCTAssertEqual(nodes[1].asGroupConfiguration(registry: registry).footer, "Applies to this device.")

        let result = try XCTUnwrap(DefaultSettingsSearch().search(nodes: nodes, query: "Appearance").first)
        XCTAssertEqual(result.entry.title, "Appearance")
        XCTAssertEqual(result.destination.pageIDs, [try XCTUnwrap(nodes[1].children?.first?.id)])
        XCTAssertNotNil(registry.view(for: result.entry.id))
    }

    @MainActor
    func testUntitledSectionsKeepSeparateRegistrationsInIncrementalIndex() {
        let store = SettingsIndexStore()
        store.setContent(untitledSections())
        let nodes = store.snapshot.nodes

        XCTAssertEqual(nodes.count, 2)
        XCTAssertEqual(Set(nodes.map(\.id)).count, 2)
        XCTAssertEqual(store.registry.children(for: nodes[0].id)?.map(\.title), ["Profile"])
        XCTAssertEqual(store.registry.children(for: nodes[1].id)?.map(\.title), ["Appearance"])
        XCTAssertEqual(nodes[1].asGroupConfiguration(registry: store.registry).footer, "Applies to this device.")
    }

    @MainActor
    func testUntitledSectionAcceptsExplicitModelIdentity() throws {
        let sections = (0..<3).map { index in
            SettingsSection { Text("Settings") }.settingsID("section-\(index)")
        }
        let scope = SettingsContentScope(registry: SettingsNodeViewRegistry())
        let nodes = sections.flatMap { $0.makeNodes(in: scope) }

        XCTAssertEqual(Set(nodes.map(\.id)).count, 3)
        XCTAssertEqual(nodes.map(\.id), (0..<3).map { SettingsContentScope.identity("section-\($0)") })
    }

    @MainActor
    func testResolvedGroupsRetainFooterWithinTheirHost() throws {
        let registry = SettingsNodeViewRegistry()
        let group = SettingsGroup("Account", .inline, footer: "Applies to all devices.") {
            Text("Account preferences")
        }
        let node = try XCTUnwrap(group.makeNodes(in: SettingsContentScope(registry: registry)).first)

        XCTAssertEqual(node.asGroupConfiguration(registry: registry).footer, "Applies to all devices.")
        XCTAssertNil(node.asGroupConfiguration(registry: SettingsNodeViewRegistry()).footer)

        registry.clear()
        XCTAssertNil(node.asGroupConfiguration(registry: registry).footer)
    }

    @MainActor
    func testAppOwnedCardForwardsSearchAndLiveControlRegistration() throws {
        let registry = SettingsNodeViewRegistry()
        let otherHost = SettingsNodeViewRegistry()
        let nodes = AppOwnedCard().makeNodes(in: SettingsContentScope(registry: registry))
        let results = DefaultSettingsSearch().search(nodes: nodes, query: "sync")
        let item = try XCTUnwrap(results.first?.matches.first?.entry)

        XCTAssertEqual(item.title, "Sync")
        XCTAssertNotNil(registry.view(for: item.id))
        XCTAssertNil(otherHost.view(for: item.id))
    }

    @MainActor
    func testExplicitPageSectionAndActionKeepMetadataAndRegistrationTogether() throws {
        let registry = SettingsNodeViewRegistry()
        let page = SettingsPage("Calendar") {
            SettingsSection("Manage") {
                Button("Add") {}.indexed("Add Workflow")
                    .settingsSearchEntry(systemImage: "plus", terms: ["new automation"], kind: .action)
            }
        }.settingsSearchEntry(title: "Calendar Preferences")
        let nodes = page.makeNodes(in: SettingsContentScope(registry: registry))
        let root = try XCTUnwrap(nodes.first)
        let result = try XCTUnwrap(DefaultSettingsSearch().search(nodes: nodes, query: "new automation").first)
        XCTAssertEqual(root.kind, .page)
        XCTAssertEqual(root.title, "Calendar")
        XCTAssertEqual(root.searchTitle, "Calendar Preferences")
        XCTAssertEqual(root.children?.first?.kind, .section)
        XCTAssertEqual(result.entry.kind, .action)
        XCTAssertEqual(result.entry.systemImage, "plus")
        XCTAssertEqual(result.destination.pageIDs, [root.id])
        XCTAssertEqual(result.destination.revealID, result.entry.id)
        XCTAssertNotNil(registry.view(for: result.entry.id))
        XCTAssertEqual(registry.children(for: root.id)?.first?.id, root.children?.first?.id)
    }

    @MainActor
    func testOrdinaryViewDestinationIndexesPageAndTagsWithoutTraversingContents() throws {
        let registry = SettingsNodeViewRegistry()
        let page = SettingsPage("Storage") {
            StorageDashboard()
        }.settingsTags(["disk", "cache"])
        let nodes = page.makeNodes(in: SettingsContentScope(registry: registry))
        let root = try XCTUnwrap(nodes.first)
        let search = DefaultSettingsSearch()

        XCTAssertEqual(root.kind, .page)
        XCTAssertEqual(root.children?.count, 0)
        XCTAssertNotNil(registry.view(for: root.id))
        for query in ["Storage", "disk", "cache"] {
            let result = try XCTUnwrap(search.search(nodes: nodes, query: query).first)
            XCTAssertEqual(result.entry.id, root.id)
            XCTAssertEqual(result.destination.pageIDs, [root.id])
        }
        XCTAssertTrue(search.search(nodes: nodes, query: "Erase Cache").isEmpty)
    }

    @MainActor
    func testAppOwnedCardCanBeExcludedWithoutLosingItsContentRegistration() throws {
        let registry = SettingsNodeViewRegistry()
        let nodes = AppOwnedCard().unindexed()
            .makeNodes(in: SettingsContentScope(registry: registry))
        let group = try XCTUnwrap(nodes.first)

        XCTAssertTrue(DefaultSettingsSearch().search(nodes: nodes, query: "sync").isEmpty)
        XCTAssertNotNil(registry.view(for: group.id))
        XCTAssertEqual(group.asGroupConfiguration(registry: registry).footer, "Applies to all devices.")
    }
}

/// Exercises custom rendering that contributes metadata without a style protocol.
private struct AppOwnedCard: SettingsContent {
    private var controls: some SettingsContent {
        Toggle("Sync", isOn: .constant(true)).indexed("Sync", tags: ["cloud"])
    }

    var body: some View {
        VStack { controls }.padding()
    }

    private var hierarchy: some SettingsContent {
        SettingsGroup("Account", .inline, footer: "Applies to all devices.") { controls }
    }

    func makeNodes() -> [SettingsNode] { hierarchy.makeNodes() }

    func makeNodes(in scope: SettingsContentScope) -> [SettingsNode] {
        hierarchy.makeNodes(in: scope)
    }
}

/// A plain SwiftUI view keeps its contents opaque to the settings index.
private struct StorageDashboard: View {
    var body: some View {
        Button("Erase Cache") {}.indexed("Erase Cache")
    }
}
