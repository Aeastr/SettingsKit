import SwiftUI
import XCTest
@testable import SettingsKit

@MainActor
final class SettingsSearchIndexTests: XCTestCase {
    func testRoundTripPreservesMetadataAndRoutes() throws {
        let index = SettingsSearchIndex(content: SettingsPage("Network") {
            SettingsSection("Connections", footer: "Live footer") {
                Text("Join").indexed("Join Network", tags: ["wireless"], id: "join")
                    .settingsSearchEntry(systemImage: "wifi", terms: ["connect"], kind: .action, selection: .reveal)
                Text("Private").indexed("Private").unindexed()
            }.settingsSearchEntry(isResult: false)
        }.settingsID("network"))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".json")
        defer { try? FileManager.default.removeItem(at: url) }
        try index.write(to: url)
        let loaded = try SettingsSearchIndex(contentsOf: url)
        // Node equality compares identity only; compare complete serialized data too.
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        XCTAssertEqual(try encoder.encode(index), try encoder.encode(loaded))
        let match = try XCTUnwrap(loaded.search(query: "connect").first)
        XCTAssertEqual(match.entry.kind, .action)
        XCTAssertEqual(match.entry.systemImage, "wifi")
        XCTAssertEqual(match.destination.pageIDs, [index.nodes[0].id])
        XCTAssertEqual(match.destination.revealID, match.entry.id)
        XCTAssertTrue(loaded.search(query: "Private").isEmpty)
        let regenerated = SettingsSearchIndex(content: SettingsPage("Network") {
            SettingsSection("Connections") {
                Text("Join").indexed("Join Network", tags: [], id: "join")
            }
        }.settingsID("network"))
        XCTAssertEqual(regenerated.search(query: "Join").first?.destination, match.destination)
    }

    func testUnknownVersionIsRejected() throws {
        let data = Data(#"{"version":2,"nodes":[]}"#.utf8)
        XCTAssertThrowsError(try JSONDecoder().decode(SettingsSearchIndex.self, from: data))
    }

    func testIdentityHasAStableCrossProcessDigest() {
        // SHA-256("abc"), first 16 bytes. This fixed value catches process-seeded hashing.
        XCTAssertEqual(SettingsContentScope.identity("abc").uuidString, "BA7816BF-8F01-CFEA-4141-40DE5DAE2223")
    }
}
