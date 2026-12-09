import XCTest
@testable import SettingsKit

final class SettingsNavigationHistoryTests: XCTestCase {
    private struct Location: Equatable {
        let category: String
        var pages: [String] = []
    }

    func testRestoresCategoryAndNestedPagesTogether() {
        let general = Location(category: "General")
        let keyboard = Location(category: "General", pages: ["Keyboard"])
        let appearance = Location(category: "Appearance")
        var history = SettingsNavigationHistory(initialLocation: general)
        history.record(keyboard)
        history.record(appearance)

        XCTAssertEqual(history.goBack(), keyboard)
        history.record(keyboard) // Observing a restored location must preserve Forward.
        XCTAssertTrue(history.canGoForward)
        XCTAssertEqual(history.goBack(), general)
        XCTAssertNil(history.goBack())
        XCTAssertEqual(history.goForward(), keyboard)
        XCTAssertEqual(history.goForward(), appearance)
        XCTAssertNil(history.goForward())
    }

    func testNewVisitReplacesForwardBranchAndDuplicateVisitsDoNotGrowHistory() {
        var history = SettingsNavigationHistory(initialLocation: "General")
        history.record("Keyboard")
        history.record("Appearance")
        XCTAssertEqual(history.goBack(), "Keyboard")
        history.record("Storage")
        history.record("Storage")

        XCTAssertFalse(history.canGoForward)
        XCTAssertEqual(history.goBack(), "Keyboard")
        XCTAssertEqual(history.goForward(), "Storage")
        XCTAssertNil(history.goForward())
    }

    func testNativePopRetainsForwardLocationsIncludingMultiplePoppedPages() {
        var history = SettingsNavigationHistory(initialLocation: "Settings")
        history.record("General")
        history.record("Keyboard")
        history.record("Settings", isBackNavigation: true)

        XCTAssertFalse(history.canGoBack)
        XCTAssertEqual(history.goForward(), "General")
        XCTAssertEqual(history.goForward(), "Keyboard")
        history.record("General", isBackNavigation: true)
        XCTAssertEqual(history.goForward(), "Keyboard")
    }

    func testInitialSplitSelectionReplacesEmptyDetailWithoutDiscardingLaterHistory() {
        var history = SettingsNavigationHistory(initialLocation: "Empty")
        history.record("General", replacingInitialLocation: true)
        XCTAssertFalse(history.canGoBack)
        history.record("Appearance")
        history.record("Storage", replacingInitialLocation: true)
        XCTAssertEqual(history.goBack(), "Appearance")
        XCTAssertEqual(history.goBack(), "General")
    }

    func testEmptyHistoryAndIndependentInstances() {
        var first = SettingsNavigationHistory<String>()
        var second = SettingsNavigationHistory<String>()
        XCTAssertNil(first.goBack())
        XCTAssertNil(first.goForward())
        first.record("General")
        first.record("Keyboard")
        second.record("Appearance")
        XCTAssertNil(second.goBack())
        XCTAssertEqual(first.goBack(), "General")
        XCTAssertEqual(second.current, "Appearance")
    }
}
