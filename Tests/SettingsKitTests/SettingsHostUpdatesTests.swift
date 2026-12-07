#if os(macOS)
import AppKit
import Observation
import SwiftUI
import XCTest
@testable import SettingsKit

@MainActor
final class SettingsHostUpdatesTests: XCTestCase {
    func testObservedDeclarationsUpdateSearchAndRemoveRegistrations() async throws {
        let model = DynamicSettingsModel()
        let recorder = HostRecorder()
        let host = NSHostingView(rootView: SettingsHost(
            container: DynamicSettings(model: model, recorder: recorder),
            initialSearchText: "cloud"
        ) { context in
            recorder.context = context
            return context.rootContent
        })
        host.frame = NSRect(x: 0, y: 0, width: 400, height: 400)
        await waitFor(host) { recorder.context != nil }
        XCTAssertTrue(try XCTUnwrap(recorder.context).nodes.isEmpty)

        model.isVisible = true
        await waitFor(host) { recorder.context?.searchResults.count == 1 }
        let context = try XCTUnwrap(recorder.context)
        let page = try XCTUnwrap(context.nodes.first)
        XCTAssertEqual(page.title, "Account")
        XCTAssertNotNil(context.indexedView(for: page))
        let item = try XCTUnwrap(page.children?.first)
        let destination = try XCTUnwrap(context.searchResults.first).destination

        let builds = recorder.indexBuilds
        model.title = "Profile"
        model.terms = ["identity"]
        await waitFor(host) { recorder.context?.nodes.first?.title == "Profile" }
        XCTAssertGreaterThan(recorder.indexBuilds, builds)
        XCTAssertEqual(recorder.context?.searchText.wrappedValue, "cloud")
        XCTAssertTrue(try XCTUnwrap(recorder.context).searchResults.isEmpty)
        recorder.context?.searchText.wrappedValue = "identity"
        await waitFor(host) { recorder.context?.searchResults.count == 1 }

        model.isExcluded = true
        await waitFor(host) { recorder.context?.nodes.first?.isIncludedInSearch == false }
        XCTAssertTrue(try XCTUnwrap(recorder.context).searchResults.isEmpty)

        model.isVisible = false
        await waitFor(host) { recorder.context?.nodes.isEmpty == true }
        let updated = try XCTUnwrap(recorder.context)
        XCTAssertNil(updated.indexedView(for: page))
        XCTAssertNil(updated.indexedView(for: item))
        XCTAssertFalse(updated.open(destination))
    }

    func testRetainedDestinationUsesCurrentDeclaration() async throws {
        let model = DynamicSettingsModel()
        model.isVisible = true
        let recorder = HostRecorder()
        let host = NSHostingView(rootView: SettingsHost(
            container: DynamicSettings(model: model, recorder: recorder)
        ) { context in
            recorder.context = context
            if recorder.destination == nil, let page = context.nodes.first {
                recorder.destination = context.groupConfiguration(for: page)
            }
            return recorder.destination?.content
        })
        host.frame = NSRect(x: 0, y: 0, width: 400, height: 400)
        await waitFor(host) { recorder.renderedTitle == "Account" }
        let originalID = try XCTUnwrap(recorder.destination).id

        model.title = "Profile"
        await waitFor(host) { recorder.renderedTitle == "Profile" }
        XCTAssertEqual(recorder.destination?.id, originalID)
    }

    func testLiveControlObservationDoesNotReevaluateDeclarations() async throws {
        let model = DynamicSettingsModel()
        let recorder = HostRecorder()
        let host = NSHostingView(rootView: SettingsHost(
            container: LiveControlSettings(model: model, recorder: recorder)
        ) { context in
            recorder.context = context
            recorder.hostUpdates += 1
            return context.rootContent
        })
        host.frame = NSRect(x: 0, y: 0, width: 400, height: 400)
        await waitFor(host) { recorder.renderedTitle == "Off" }
        let updates = recorder.hostUpdates

        model.isEnabled = true
        await waitFor(host) { recorder.renderedTitle == "On" }
        XCTAssertEqual(recorder.hostUpdates, updates)
    }

    func testSearchNavigationAndRevealReuseThousandEntryIndex() async throws {
        let recorder = HostRecorder()
        let host = NSHostingView(rootView: SettingsHost(
            container: LargeSettings(recorder: recorder)
        ) { context in
            recorder.context = context
            recorder.hostUpdates += 1
            return Text("Search shell")
        })
        host.frame = NSRect(x: 0, y: 0, width: 400, height: 400)
        await waitFor(host) { recorder.context != nil }
        XCTAssertEqual(recorder.context?.nodes.first?.children?.count, 1_000)
        let builds = recorder.indexBuilds
        XCTAssertGreaterThan(builds, 0)

        for query in ["s", "se", "set", "sett", "setti", "settin", "setting", "setting 9", "setting 99", "setting 999"] {
            let updates = recorder.hostUpdates
            recorder.context?.searchText.wrappedValue = query
            await waitFor(host) { recorder.hostUpdates > updates }
            XCTAssertEqual(recorder.indexBuilds, builds, "Query: \(query)")
        }
        let result = try XCTUnwrap(recorder.context?.searchResults.first)
        XCTAssertEqual(result.entry.title, "Setting 999")
        XCTAssertTrue(try XCTUnwrap(recorder.context).open(result.destination))
        await waitFor(host) { recorder.context?.navigationPath.wrappedValue.count == 1 && recorder.context?.isSearching == false }
        XCTAssertEqual(recorder.indexBuilds, builds)

        let reveal = try XCTUnwrap(recorder.context?.revealRequest)
        recorder.context?.completeReveal(reveal)
        await waitFor(host) { recorder.context?.revealRequest == nil }
        XCTAssertEqual(recorder.indexBuilds, builds)
    }

    func testRepeatedLargeDeclarationUpdatesReplaceRegistrations() async throws {
        let model = DynamicSettingsModel()
        let recorder = HostRecorder()
        let host = NSHostingView(rootView: SettingsHost(
            container: DynamicLargeSettings(model: model, recorder: recorder)
        ) { context in
            recorder.context = context
            return Text("Index observer")
        })
        host.frame = NSRect(x: 0, y: 0, width: 400, height: 400)
        await waitFor(host) { recorder.context?.nodes.first?.children?.count == 1_000 }
        let lastItem = try XCTUnwrap(recorder.context?.nodes.first?.children?.last)

        for update in 0..<20 {
            let previousBuilds = recorder.indexBuilds
            let count = update.isMultiple(of: 2) ? 500 : 1_000
            let title = "Batch \(update)"
            model.itemCount = count
            model.title = title
            await waitFor(host) {
                recorder.context?.nodes.first?.title == title &&
                    recorder.context?.nodes.first?.children?.count == count
            }
            XCTAssertGreaterThan(recorder.indexBuilds, previousBuilds)
            let context = try XCTUnwrap(recorder.context)
            XCTAssertEqual(context.indexedView(for: lastItem) != nil, count == 1_000)
        }
    }

    func testMountedHostKeepsUnchangedPageBuilderCached() async throws {
        let left = DynamicSettingsModel()
        let right = DynamicSettingsModel()
        let recorder = HostRecorder()
        let host = NSHostingView(rootView: SettingsHost(
            container: IndependentPagesSettings(left: left, right: right, recorder: recorder)
        ) { context in
            recorder.context = context
            return Text("Settings shell")
        })
        host.frame = NSRect(x: 0, y: 0, width: 400, height: 400)
        await waitFor(host) { recorder.context?.nodes.count == 2 }
        let rightBuilds = recorder.rightBuilds
        let leftBuilds = recorder.leftBuilds
        left.title = "Updated title"
        await waitFor(host) { recorder.context?.nodes.first?.children?.first?.title == "Updated title" }
        XCTAssertEqual(recorder.leftBuilds, leftBuilds + 1)
        XCTAssertEqual(recorder.rightBuilds, rightBuilds)
    }

    func testParentStateUpdatesIndexAndResolvesPendingRoute() async throws {
        let recorder = HostRecorder()
        let request = SettingsNavigationRequest(groupTitles: ["Advanced"])
        let host = NSHostingView(rootView: ParentSettings(recorder: recorder, request: request))
        host.frame = NSRect(x: 0, y: 0, width: 400, height: 400)
        await waitFor(host) { recorder.visibility != nil && recorder.context != nil }
        XCTAssertTrue(try XCTUnwrap(recorder.context).nodes.isEmpty)

        recorder.visibility?.wrappedValue = true
        await waitFor(host) { recorder.context?.selectedGroup.wrappedValue?.title == "Advanced" }
        XCTAssertEqual(recorder.context?.nodes.first?.title, "Advanced")
        XCTAssertEqual(recorder.navigationResults, [true])
    }

    func testNavigationRequestInstallsCompleteNestedPath() async throws {
        let recorder = HostRecorder()
        let request = SettingsNavigationRequest(groupTitles: ["General", "Shortcuts", "Advanced"])
        let host = NSHostingView(rootView: SettingsHost(
            container: NestedNavigationSettings(),
            navigationRequest: request,
            onNavigationResult: { _, resolved in recorder.navigationResults.append(resolved) }
        ) { context in
            recorder.context = context
            return Text("Navigation observer")
        })
        host.frame = NSRect(x: 0, y: 0, width: 400, height: 400)
        await waitFor(host) { recorder.context?.navigationPath.wrappedValue.count == 2 }

        let context = try XCTUnwrap(recorder.context)
        let general = try XCTUnwrap(context.nodes.first)
        let shortcuts = try XCTUnwrap(general.children?.first)
        let advanced = try XCTUnwrap(shortcuts.children?.first)
        var expected = NavigationPath()
        expected.append(try XCTUnwrap(context.groupConfiguration(for: shortcuts)))
        expected.append(try XCTUnwrap(context.groupConfiguration(for: advanced)))
        XCTAssertEqual(context.selectedGroup.wrappedValue?.id, general.id)
        XCTAssertEqual(context.navigationPath.wrappedValue, expected)
        XCTAssertEqual(recorder.navigationResults, [true])

        context.searchText.wrappedValue = "Advanced"
        await waitFor(host) { recorder.context?.searchResults.count == 1 }
        XCTAssertEqual(recorder.context?.navigationPath.wrappedValue, expected)
        XCTAssertEqual(recorder.navigationResults, [true])
    }

    private func waitFor<V: View>(_ host: NSHostingView<V>, condition: () -> Bool,
                                 file: StaticString = #filePath, line: UInt = #line) async {
        for _ in 0..<100 {
            host.layoutSubtreeIfNeeded()
            if condition() { return }
            try? await Task.sleep(for: .milliseconds(10))
        }
        XCTFail("SwiftUI did not publish the expected settings update", file: file, line: line)
    }
}

@MainActor @Observable
private final class DynamicSettingsModel {
    var isVisible = false
    var isEnabled = false
    var itemCount = 1_000
    var title = "Account"
    var terms = ["cloud"]
    var isExcluded = false
}

@MainActor
private final class HostRecorder {
    var leftBuilds = 0
    var rightBuilds = 0
    var indexBuilds = 0
    var hostUpdates = 0
    var context: SettingsPresentationContext?
    var destination: SettingsGroupConfiguration?
    var renderedTitle: String?
    var visibility: Binding<Bool>?
    var navigationResults: [Bool] = []
}

private struct DynamicSettings: SettingsContainer {
    let model: DynamicSettingsModel
    let recorder: HostRecorder

    var body: some View { EmptyView() }

    var settingsBody: some SettingsContent {
        ObservedSettingsContent(model: model, recorder: recorder)
    }
}

// Read dependencies in an extracted SettingsContent body as well as the root.
private struct ObservedSettingsContent: SettingsContent {
    let model: DynamicSettingsModel
    let recorder: HostRecorder

    @SettingsContentBuilder
    var body: some SettingsContent {
        if model.isVisible {
            if model.isExcluded {
                page.unindexed()
            } else {
                page
            }
        }
    }

    func makeNodes(in scope: SettingsContentScope) -> [SettingsNode] {
        recorder.indexBuilds += 1
        return body.makeNodes(in: scope)
    }

    private var page: some SettingsContent {
        SettingsPage(model.title) {
            DestinationProbe(title: model.title, recorder: recorder)
                .indexed("Sync", tags: model.terms)
        }
        .settingsID("account")
    }
}

private struct DestinationProbe: View {
    let title: String
    let recorder: HostRecorder

    var body: some View {
        recorder.renderedTitle = title
        return Text(title)
    }
}

private struct LiveControlSettings: SettingsContainer {
    let model: DynamicSettingsModel
    let recorder: HostRecorder
    var body: some View { EmptyView() }

    var settingsBody: some SettingsContent {
        LiveControl(model: model, recorder: recorder).indexed("Enabled")
    }
}

private struct LiveControl: View {
    let model: DynamicSettingsModel
    let recorder: HostRecorder

    var body: some View {
        recorder.renderedTitle = model.isEnabled ? "On" : "Off"
        return Text(model.isEnabled ? "On" : "Off")
    }
}

private struct LargeSettings: SettingsContainer {
    let recorder: HostRecorder
    var body: some View { EmptyView() }

    var settingsBody: some SettingsContent {
        CountedLargeContent(recorder: recorder)
    }
}

private struct DynamicLargeSettings: SettingsContainer {
    let model: DynamicSettingsModel
    let recorder: HostRecorder
    var body: some View { EmptyView() }

    var settingsBody: some SettingsContent {
        CountedLargeContent(recorder: recorder, itemCount: model.itemCount, title: model.title)
    }
}

private struct CountedLargeContent: SettingsContent {
    let recorder: HostRecorder
    var itemCount = 1_000
    var title = "Bulk"

    var body: some SettingsContent {
        SettingsPage(title) {
            ForEach(0..<itemCount, id: \.self) { index in
                Text("Value").indexed("Setting \(index)")
            }
        }.settingsID("bulk")
    }

    func makeNodes(in scope: SettingsContentScope) -> [SettingsNode] {
        recorder.indexBuilds += 1
        return body.makeNodes(in: scope)
    }
}

private struct ParentSettings: View {
    let recorder: HostRecorder
    let request: SettingsNavigationRequest
    @State private var isVisible = false

    var body: some View {
        recorder.visibility = $isVisible
        return SettingsHost(
            container: ConditionalSettings(isVisible: isVisible),
            navigationRequest: request,
            onNavigationResult: { _, resolved in recorder.navigationResults.append(resolved) }
        ) { context in
            recorder.context = context
            return context.rootContent
        }
    }
}

private struct IndependentPagesSettings: SettingsContainer {
    let left: DynamicSettingsModel
    let right: DynamicSettingsModel
    let recorder: HostRecorder
    var body: some View { EmptyView() }

    var settingsBody: some SettingsContent {
        SettingsPage("Left") {
            let _ = recorder.leftBuilds += 1
            Text("Value").indexed(left.title)
        }
        SettingsPage("Right") {
            let _ = recorder.rightBuilds += 1
            Text("Value").indexed(right.title)
        }
    }
}

private struct ConditionalSettings: SettingsContainer {
    let isVisible: Bool
    var body: some View { EmptyView() }

    var settingsBody: some SettingsContent {
        if isVisible {
            SettingsPage("Advanced") { Text("Diagnostics") }
        }
    }
}

private struct NestedNavigationSettings: SettingsContainer {
    var body: some View { EmptyView() }

    var settingsBody: some SettingsContent {
        SettingsPage("General") {
            SettingsPage("Shortcuts") {
                SettingsPage("Advanced") { Text("Options") }
            }
        }
    }
}
#endif
