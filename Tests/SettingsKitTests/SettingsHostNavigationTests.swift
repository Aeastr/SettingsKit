#if os(macOS)
import AppKit
import SwiftUI
import XCTest
@testable import SettingsKit

@MainActor
final class SettingsHostNavigationTests: XCTestCase {
    func testSplitHistoryRestoresNestedPageAndClearsSearchAndReveal() async throws {
        let recorder = NavigationRecorder()
        let host = makeHost(recorder)
        await waitFor(host) { recorder.context?.nodes.count == 2 }
        let general = try XCTUnwrap(recorder.context?.nodes.first)
        let keyboard = try XCTUnwrap(general.children?.first)
        let appearance = try XCTUnwrap(recorder.context?.nodes.last)
        let accent = try XCTUnwrap(appearance.children?.first)

        XCTAssertTrue(try XCTUnwrap(recorder.context).open(SettingsDestination(pageIDs: [general.id]), style: .split))
        await waitFor(host) { recorder.context?.selectedGroup.wrappedValue?.id == general.id }
        XCTAssertFalse(try XCTUnwrap(recorder.context).canGoBack, "Initial split selection replaces empty detail")
        XCTAssertTrue(try XCTUnwrap(recorder.context).open(SettingsDestination(pageIDs: [general.id, keyboard.id]), style: .split))
        let nestedPath = try XCTUnwrap(recorder.context).navigationPath.wrappedValue
        XCTAssertEqual(nestedPath.count, 1)
        XCTAssertTrue(try XCTUnwrap(recorder.context).open(
            SettingsDestination(pageIDs: [appearance.id], revealID: accent.id), style: .split
        ))
        recorder.context?.searchText.wrappedValue = "Accent"
        await waitFor(host) { recorder.context?.isSearching == true && recorder.context?.canGoBack == true }
        XCTAssertNotNil(recorder.context?.revealRequest)

        XCTAssertTrue(try XCTUnwrap(recorder.context).goBack())
        await waitFor(host) { recorder.context?.selectedGroup.wrappedValue?.id == general.id }
        XCTAssertEqual(recorder.context?.navigationPath.wrappedValue, nestedPath)
        XCTAssertEqual(recorder.context?.searchText.wrappedValue, "")
        XCTAssertNil(recorder.context?.revealRequest)
        XCTAssertTrue(try XCTUnwrap(recorder.context).canGoForward)
        XCTAssertTrue(try XCTUnwrap(recorder.context).goForward())
        await waitFor(host) { recorder.context?.selectedGroup.wrappedValue?.id == appearance.id }
        XCTAssertEqual(recorder.context?.navigationPath.wrappedValue.count, 0)
        XCTAssertNil(recorder.context?.revealRequest)
    }

    func testNativeStackPopPreservesForwardButExplicitParentRouteIsANewVisit() async throws {
        let recorder = NavigationRecorder()
        let host = makeHost(recorder)
        await waitFor(host) { recorder.context?.nodes.count == 2 && recorder.visibility != nil }
        let general = try XCTUnwrap(recorder.context?.nodes.first)
        let keyboard = try XCTUnwrap(general.children?.first)

        XCTAssertTrue(try XCTUnwrap(recorder.context).open(SettingsDestination(pageIDs: [general.id])))
        XCTAssertTrue(try XCTUnwrap(recorder.context).open(SettingsDestination(pageIDs: [general.id, keyboard.id])))
        await waitFor(host) { recorder.context?.navigationPath.wrappedValue.count == 2 }
        recorder.context?.navigationPath.wrappedValue.removeLast()
        // Forward is actionable in the binding setter's transaction, without
        // waiting for a returning destination or another SwiftUI render.
        XCTAssertEqual(recorder.visibility?.showsForward, true)
        XCTAssertTrue(try XCTUnwrap(recorder.context).goForward())
        XCTAssertEqual(recorder.visibility?.showsForward, false)
        await waitFor(host) { recorder.context?.navigationPath.wrappedValue.count == 2 }

        XCTAssertTrue(try XCTUnwrap(recorder.context).open(SettingsDestination(pageIDs: [general.id])))
        await waitFor(host) { recorder.context?.navigationPath.wrappedValue.count == 1 }
        XCTAssertFalse(try XCTUnwrap(recorder.context).canGoForward)
        XCTAssertTrue(try XCTUnwrap(recorder.context).goBack())
        await waitFor(host) { recorder.context?.navigationPath.wrappedValue.count == 2 }
        XCTAssertTrue(try XCTUnwrap(recorder.context).canGoForward)
    }

    func testHostsHaveIndependentHistoryAndInvalidRoutesLeaveItUnchanged() async throws {
        let first = NavigationRecorder()
        let second = NavigationRecorder()
        let firstHost = makeHost(first)
        let secondHost = makeHost(second)
        await waitFor(firstHost) { first.context?.nodes.count == 2 }
        await waitFor(secondHost) { second.context?.nodes.count == 2 }
        let page = try XCTUnwrap(first.context?.nodes.first)
        XCTAssertTrue(try XCTUnwrap(first.context).open(SettingsDestination(pageIDs: [page.id])))
        await waitFor(firstHost) { first.context?.canGoBack == true }

        XCTAssertFalse(try XCTUnwrap(second.context).canGoBack)
        XCTAssertFalse(try XCTUnwrap(second.context).goBack())
        XCTAssertFalse(try XCTUnwrap(second.context).goForward())
        XCTAssertFalse(try XCTUnwrap(first.context).open(SettingsDestination(pageIDs: [UUID()])))
        XCTAssertTrue(try XCTUnwrap(first.context).canGoBack)
        XCTAssertTrue(try XCTUnwrap(first.context).goBack())
        await waitFor(firstHost) { first.context?.navigationPath.wrappedValue.isEmpty == true }
        XCTAssertTrue(try XCTUnwrap(first.context).canGoForward)
        XCTAssertFalse(try XCTUnwrap(second.context).canGoForward)
    }

    func testRecentPagesTrackRoutesWithoutChangingBackHistory() async throws {
        let recorder = NavigationRecorder()
        let host = makeHost(recorder)
        await waitFor(host) { recorder.context?.nodes.count == 2 }
        let general = try XCTUnwrap(recorder.context?.nodes.first)
        let keyboard = try XCTUnwrap(general.children?.first)
        let appearance = try XCTUnwrap(recorder.context?.nodes.last)
        let accent = try XCTUnwrap(appearance.children?.first)
        XCTAssertTrue(try XCTUnwrap(recorder.context).recentPages.isEmpty)

        XCTAssertTrue(try XCTUnwrap(recorder.context).open(SettingsDestination(pageIDs: [general.id, keyboard.id])))
        XCTAssertTrue(try XCTUnwrap(recorder.context).open(SettingsDestination(pageIDs: [appearance.id], revealID: accent.id)))
        await waitFor(host) { recorder.context?.recentPages.count == 2 }
        XCTAssertEqual(recorder.context?.recentPages.map(\.id), [appearance.id, keyboard.id])
        XCTAssertNil(recorder.context?.recentPages.first?.destination.revealID)
        XCTAssertFalse(try XCTUnwrap(recorder.context).open(SettingsDestination(pageIDs: [UUID()])))
        XCTAssertTrue(try XCTUnwrap(recorder.context).open(SettingsDestination(pageIDs: [general.id, keyboard.id])))
        await waitFor(host) { recorder.context?.recentPages.first?.id == keyboard.id }
        XCTAssertEqual(recorder.context?.recentPages.map(\.id), [keyboard.id, appearance.id])
        XCTAssertEqual(recorder.context?.recentPages.first?.destination.pageIDs, [general.id, keyboard.id])
        XCTAssertTrue(try XCTUnwrap(recorder.context).canGoBack)
    }

    func testMountedPagesRecordNativeNavigationVisits() async throws {
        let recorder = NavigationRecorder()
        let host = NSHostingView(rootView: SettingsHost(container: NavigationFixture()) { context in
            recorder.context = context
            return context.selectedGroup.wrappedValue?.content
        })
        host.frame = NSRect(x: 0, y: 0, width: 400, height: 400)
        await waitFor(host) { recorder.context?.nodes.count == 2 }
        let page = try XCTUnwrap(recorder.context?.nodes.first)
        recorder.context?.selectedGroup.wrappedValue = try XCTUnwrap(recorder.context).groupConfiguration(for: page)
        await waitFor(host) { recorder.context?.recentPages.first?.id == page.id }
    }

    private func makeHost(_ recorder: NavigationRecorder) -> NSHostingView<some View> {
        let host = NSHostingView(rootView: SettingsHost(container: NavigationFixture()) { context in
            recorder.context = context
            return NavigationAvailabilityProbe(recorder: recorder)
        })
        host.frame = NSRect(x: 0, y: 0, width: 400, height: 400)
        return host
    }

    private func waitFor<V: View>(_ host: NSHostingView<V>, condition: () -> Bool,
                                 file: StaticString = #filePath, line: UInt = #line) async {
        for _ in 0..<100 {
            host.layoutSubtreeIfNeeded()
            if condition() { return }
            try? await Task.sleep(for: .milliseconds(10))
        }
        XCTFail("Navigation state did not update", file: file, line: line)
    }
}

@MainActor
private final class NavigationRecorder {
    var context: SettingsPresentationContext?
    var visibility: SettingsNavigationVisibility?
}

private struct NavigationAvailabilityProbe: View {
    let recorder: NavigationRecorder
    @Environment(\.settingsNavigationActions) private var actions

    var body: some View {
        recorder.visibility = actions?.visibility
        return Text("Settings shell")
    }
}

private struct NavigationFixture: SettingsContainer {
    var body: some View { EmptyView() }

    var settingsBody: some SettingsContent {
        SettingsPage("General") {
            SettingsPage("Keyboard") {
                Text("Enabled").indexed("Shortcut")
            }
        }
        SettingsPage("Appearance") {
            Text("Indigo").indexed("Accent")
        }
    }
}
#endif
