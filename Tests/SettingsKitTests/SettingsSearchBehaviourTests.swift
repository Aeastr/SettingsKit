import Foundation
import SwiftUI
import XCTest
@testable import SettingsKit

final class SettingsSearchBehaviourTests: XCTestCase {
    private func page(_ title: String, _ children: [SettingsNode] = [],
                      search: SettingsSearchMetadata = .init()) -> SettingsNode {
        .group(id: UUID(), title: title, tags: [], presentation: .navigation, children: children, search: search)
    }
    private func section(_ title: String, _ children: [SettingsNode],
                         search: SettingsSearchMetadata = .init()) -> SettingsNode {
        .group(id: UUID(), title: title, tags: [], presentation: .inline, children: children, search: search)
    }
    private func item(_ title: String, terms: [String] = []) -> SettingsNode {
        .item(id: UUID(), title: title, tags: terms, searchable: true)
    }

    func testAirDropReturnsOnlyThePageForAnExactPageQuery() throws {
        let control = item("Receiving", terms: ["contacts only", "everyone"])
        let airDrop = page("AirDrop", [control])
        let general = page("General", [airDrop])
        let result = try XCTUnwrap(DefaultSettingsSearch().search(nodes: [general], query: "air drop").first)
        XCTAssertEqual(result.entry.id, airDrop.id)
        XCTAssertEqual(result.matches.map(\.entry.id), [airDrop.id])
        XCTAssertEqual(result.destination, SettingsDestination(pageIDs: [general.id, airDrop.id]))
        XCTAssertEqual(result.breadcrumbs.map(\.title), ["General"])
    }

    func testSemanticPhraseRevealsOnePickerWithCompleteBreadcrumbs() throws {
        let picker = item("Screen Unknown Callers", terms: ["call screening", "never", "ask reason", "silence"])
        let calls = section("Incoming Calls", [picker])
        let phone = page("Phone", [calls])
        let apps = page("Apps", [phone])
        let results = DefaultSettingsSearch().search(nodes: [apps], query: "call screening")
        let result = try XCTUnwrap(results.first)
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(result.entry.id, picker.id)
        XCTAssertEqual(result.entry.kind, .setting)
        XCTAssertEqual(result.breadcrumbs.map(\.title), ["Apps", "Phone", "Incoming Calls"])
        XCTAssertEqual(result.destination, SettingsDestination(pageIDs: [apps.id, phone.id], revealID: picker.id))
        XCTAssertEqual(DefaultSettingsSearch().search(nodes: [apps], query: "ask reason").first?.id, picker.id)
    }

    func testOraChooserCanOpenItsDestinationOrRevealItsNavigationRow() throws {
        let google = page("Google", [item("Connect Google Account")])
        let add = page("Add", [section("Providers", [google])],
                       search: .init(title: "Add Calendars", terms: ["add calendar", "connect calendar"]))
        let calendar = page("Calendar", [section("Manage Calendars", [add])])
        let results = DefaultSettingsSearch().search(nodes: [calendar], query: "add calendar")
        let result = try XCTUnwrap(results.first)
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(result.entry.title, "Add")
        XCTAssertEqual(result.entry.searchTitle, "Add Calendars")
        XCTAssertEqual(result.destination.pageIDs, [calendar.id, add.id])
        XCTAssertNil(result.destination.revealID)
        let reveal = try XCTUnwrap(DefaultSettingsSearch(selection: .reveal).search(nodes: [calendar], query: "add calendar").first)
        XCTAssertEqual(reveal.destination, SettingsDestination(pageIDs: [calendar.id], revealID: add.id))
        let parent = try XCTUnwrap(DefaultSettingsSearch(selection: .containingPage).search(nodes: [calendar], query: "add calendar").first)
        XCTAssertEqual(parent.destination, SettingsDestination(pageIDs: [calendar.id]))
    }

    func testNamedProviderUsesAncestorContextWithoutDumpingAllProviders() {
        let google = page("Google")
        let microsoft = page("Microsoft")
        let add = page("Add Calendars", [google, microsoft])
        let calendar = page("Calendar", [add])
        let results = DefaultSettingsSearch().search(nodes: [calendar], query: "add google calendar")
        XCTAssertEqual(results.map(\.id), [google.id])
        XCTAssertEqual(DefaultSettingsSearch().search(nodes: [calendar], query: "calendar").map(\.entry.title), ["Calendar", "Add Calendars"])
    }

    func testPagesOnlyScopeStillFindsDeepPagesButIgnoresControlTerms() {
        let control = item("Background Strength", terms: ["gradient"])
        let theme = page("Theme", [control])
        let root = page("Appearance", [section("Style", [theme])])
        let search = DefaultSettingsSearch(scope: .pages)
        XCTAssertEqual(search.search(nodes: [root], query: "theme").map(\.id), [theme.id])
        XCTAssertTrue(search.search(nodes: [root], query: "gradient").isEmpty)
    }

    func testPageResultsPreserveAllMatchesAndRankUsingBestControl() throws {
        let weak = item("Launch Background Tasks")
        let exact = item("Launch")
        let unrelated = item("Notifications")
        let first = page("First", [weak])
        let second = page("Second", [exact, unrelated, item("Launch at login")])
        let results = DefaultSettingsSearch(results: .pages).search(nodes: [first, second], query: "launch")
        XCTAssertEqual(results.map(\.id), [second.id, first.id])
        let result = try XCTUnwrap(results.first)
        XCTAssertEqual(result.matches.map(\.entry.title), ["Launch", "Launch at login"])
        XCTAssertEqual(result.destination, SettingsDestination(pageIDs: [second.id]))
        XCTAssertEqual(result.matches[0].destination(), SettingsDestination(pageIDs: [second.id], revealID: exact.id))
        let revealed = DefaultSettingsSearch(results: .pages, selection: .reveal).search(nodes: [first, second], query: "launch")
        XCTAssertEqual(revealed.first?.destination.revealID, exact.id)
    }

    func testSectionsAreSearchableByDefaultAndCanOptOutWithoutHidingChildren() {
        let control = item("Theme")
        let layout = section("Display", [control])
        XCTAssertEqual(DefaultSettingsSearch().search(nodes: [layout], query: "display").map(\.id), [layout.id])
        let contextOnly = section("Display", [control], search: .init(isResult: false))
        XCTAssertTrue(DefaultSettingsSearch().search(nodes: [contextOnly], query: "display").isEmpty)
        XCTAssertEqual(DefaultSettingsSearch().search(nodes: [contextOnly], query: "theme").map(\.id), [control.id])
    }

    @MainActor
    func testColorsSectionTitleFindsItsLocationWithoutReturningItsControls() throws {
        let hierarchy = SettingsPage("Appearance") {
            SettingsSection("Colors") {
                Text("System").indexed("Theme")
                Text("Indigo").indexed("Accent Color")
            }
        }
        let appearance = try XCTUnwrap(hierarchy.makeNodes().first)
        let colors = try XCTUnwrap(appearance.children?.first)
        let results = DefaultSettingsSearch().search(nodes: [appearance], query: "colors")
        let result = try XCTUnwrap(results.first)
        XCTAssertEqual(results.map(\.id), [colors.id])
        XCTAssertEqual(result.breadcrumbs.map(\.title), ["Appearance"])
        XCTAssertEqual(result.matches.map(\.entry.id), [colors.id])
        XCTAssertEqual(result.destination, SettingsDestination(pageIDs: [appearance.id], revealID: colors.id))
        XCTAssertEqual(DefaultSettingsSearch().search(nodes: [appearance], query: "colors", within: appearance.id).map(\.id), [colors.id])

        let pages = DefaultSettingsSearch(results: .pages).search(nodes: [appearance], query: "colors")
        XCTAssertEqual(pages.map(\.id), [appearance.id])
        XCTAssertEqual(pages.first?.matches.map(\.entry.id), [colors.id])
        XCTAssertEqual(pages.first?.destination, SettingsDestination(pageIDs: [appearance.id]))
        XCTAssertEqual(DefaultSettingsSearch(results: .pages, selection: .reveal)
            .search(nodes: [appearance], query: "colors").first?.destination, result.destination)
        XCTAssertTrue(DefaultSettingsSearch(scope: .pages).search(nodes: [appearance], query: "colors").isEmpty)
    }

    func testNoMaximumDepthAndRepeatedTitlesKeepTheirOwnRoutes() {
        let first = item("Theme")
        let second = item("Theme")
        let a = page("Work", [first])
        let b = page("Personal", [second])
        var root = page("Profiles", [a, b])
        var ancestors = [root.id]
        for depth in 0..<12 {
            root = page("Level \(depth)", [section("Layout", [root])])
            ancestors.insert(root.id, at: 0)
        }
        let results = DefaultSettingsSearch().search(nodes: [root], query: "theme")
        XCTAssertEqual(results.count, 2)
        XCTAssertEqual(results[0].destination.pageIDs, ancestors + [a.id])
        XCTAssertEqual(results[1].destination.pageIDs, ancestors + [b.id])
    }

    func testExcludedSubtreeCannotMatchThroughItsAncestors() {
        let hidden = SettingsNode.group(id: UUID(), title: "Diagnostics", tags: [], presentation: .navigation,
                                        children: [item("Secret")], searchable: false)
        XCTAssertTrue(DefaultSettingsSearch().search(nodes: [page("App", [hidden])], query: "secret").isEmpty)
        XCTAssertTrue(DefaultSettingsSearch().search(nodes: [hidden], query: "diagnostics").isEmpty)
    }

    func testEmptyWhitespaceAndPunctuationQueriesHaveNoResults() {
        let nodes = [page("General", [item("Theme")])]
        for query in ["", "   ", "- & _", "\n\t"] {
            XCTAssertTrue(DefaultSettingsSearch().search(nodes: nodes, query: query).isEmpty)
        }
    }

    func testPageScopedSearchRetainsRootAncestryAndExcludesOtherPages() throws {
        let control = item("Theme")
        let profile = page("Work", [control])
        let root = page("Profiles", [profile, page("Personal", [item("Theme")])])
        let result = try XCTUnwrap(DefaultSettingsSearch().search(nodes: [root], query: "theme", within: profile.id).first)
        XCTAssertEqual(result.breadcrumbs.map(\.title), ["Profiles", "Work"])
        XCTAssertEqual(result.destination.pageIDs, [root.id, profile.id])
        XCTAssertTrue(DefaultSettingsSearch().search(nodes: [root], query: "theme", within: UUID()).isEmpty)
    }

    func testRootControlCanBeRevealedAndCollapsedToRootPage() throws {
        let control = item("Sync")
        let result = try XCTUnwrap(DefaultSettingsSearch().search(nodes: [control], query: "sync").first)
        XCTAssertEqual(result.destination, SettingsDestination(pageIDs: [], revealID: control.id))
        let collapsed = try XCTUnwrap(DefaultSettingsSearch(results: .pages, rootTitle: "Preferences").search(nodes: [control], query: "sync").first)
        XCTAssertEqual(collapsed.entry.kind, .page)
        XCTAssertEqual(collapsed.entry.title, "Preferences")
        XCTAssertEqual(collapsed.destination, SettingsDestination(pageIDs: []))
    }

    func testPerEntrySelectionOverridesGlobalDefault() throws {
        let child = page("Add", search: .init(terms: ["add calendar"], selection: .reveal))
        let root = page("Calendar", [child])
        let result = try XCTUnwrap(DefaultSettingsSearch().search(nodes: [root], query: "add calendar").first)
        XCTAssertEqual(result.destination, SettingsDestination(pageIDs: [root.id], revealID: child.id))
    }

    func testEqualScoresKeepDeclarationOrderAndNormalizeAccents() {
        let a = item("Café Theme")
        let b = item("Cafe Theme")
        XCTAssertEqual(DefaultSettingsSearch().search(nodes: [a, b], query: "cafe theme").map(\.id), [a.id, b.id])
    }

    func testAuthoredTaskPhraseRanksAboveIncidentalTitleSubstring() {
        let incidental = item("Call Screening Sound")
        let intended = item("Change Call Screening Options", terms: ["call screening"])
        let results = DefaultSettingsSearch().search(nodes: [incidental, intended], query: "call screening")
        XCTAssertEqual(results.map(\.id), [intended.id, incidental.id])
    }

    func testRouteValidationRejectsStaleOrIncorrectlyNestedTargets() throws {
        let control = item("Sync")
        let child = page("Cloud", [control])
        let root = page("Account", [section("Services", [child])])
        XCTAssertEqual(SettingsDestination(pageIDs: [root.id, child.id], revealID: control.id).resolve(in: [root])?.map(\.id), [root.id, child.id])
        XCTAssertNil(SettingsDestination(pageIDs: [child.id]).resolve(in: [root]))
        XCTAssertNil(SettingsDestination(pageIDs: [root.id], revealID: control.id).resolve(in: [root]))
        XCTAssertNil(SettingsDestination(pageIDs: [root.id, child.id], revealID: UUID()).resolve(in: [root]))
        XCTAssertNotNil(SettingsDestination(pageIDs: [root.id], revealID: child.id).resolve(in: [root]))
    }
}
