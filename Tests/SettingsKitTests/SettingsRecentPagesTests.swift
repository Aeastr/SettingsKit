#if os(macOS) || os(iOS)
import XCTest
@testable import SettingsKit

final class SettingsRecentPagesTests: XCTestCase {
    func testVisitsDeduplicateAndKeepEightNewestPages() {
        let ids = (0..<10).map { _ in UUID() }
        var recent = SettingsRecentPages()
        for id in ids { recent.record(id) }
        XCTAssertEqual(recent.pageIDs, Array(ids.reversed().prefix(8)))
        recent.record(ids[4])
        XCTAssertEqual(recent.pageIDs, [ids[4]] + ids.reversed().filter { $0 != ids[4] }.prefix(7))
        recent.record(ids[4])
        XCTAssertEqual(recent.pageIDs.count, 8)
    }

    func testCurrentMetadataCompleteRoutesAndSearchExclusions() throws {
        let parentID = UUID(), nestedID = UUID(), removedID = UUID(), hiddenID = UUID()
        var recent = SettingsRecentPages()
        for id in [removedID, hiddenID, nestedID] { recent.record(id) }
        let child = page(nestedID, "Renamed page")
        let parent = page(parentID, "Parent", children: [child])
        let hidden = page(hiddenID, "Hidden", searchable: false)
        let result = try XCTUnwrap(recent.results(in: [parent, hidden]).first)
        XCTAssertEqual(recent.results(in: [parent, hidden]).count, 1)
        XCTAssertEqual(result.entry.title, "Renamed page")
        XCTAssertEqual(result.breadcrumbs.map(\.id), [parentID])
        XCTAssertEqual(result.destination, SettingsDestination(pageIDs: [parentID, nestedID]))
        XCTAssertTrue(recent.results(in: [page(parentID, "Parent", children: [child], searchable: false)]).isEmpty)
        XCTAssertTrue(recent.results(in: [page(nestedID, "Hidden result", search: .init(isResult: false))]).isEmpty)
    }

    private func page(_ id: UUID, _ title: String, children: [SettingsNode] = [],
                      searchable: Bool = true, search: SettingsSearchMetadata = .init()) -> SettingsNode {
        .group(id: id, title: title, tags: [], presentation: .navigation,
               children: children, searchable: searchable, search: search)
    }
}
#endif
