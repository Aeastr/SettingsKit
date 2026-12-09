import XCTest
@testable import SystemSettingsReplica

@MainActor
final class ReplicaModelTests: XCTestCase {
    var defaults: UserDefaults!
    override func setUp() async throws { defaults = UserDefaults(suiteName: "ReplicaTests." + UUID().uuidString)! }
    func testWifiDisconnectsAndDisablesVPN() {
        let model = ReplicaModel(defaults: defaults)
        model.setBool("vpn", true)
        model.wifi = false
        XCTAssertFalse(model.online)
        XCTAssertEqual(model.connectedNetwork, "")
        XCTAssertFalse(model.bool("vpn"))
        model.wifi = true
        XCTAssertTrue(model.online)
    }
    func testBluetoothOffDisconnectsDevices() {
        let model = ReplicaModel(defaults: defaults)
        model.bluetoothConnections.insert("Headphones")
        model.bluetooth = false
        XCTAssertTrue(model.bluetoothConnections.isEmpty)
    }
    func testJoiningNetworkRequiresPasswordThenRemembersNetwork() {
        let model = ReplicaModel(defaults: defaults)
        model.pendingNetwork = "Office Network"
        model.networkPassword = "short"
        model.joinPendingNetwork()
        XCTAssertFalse(model.networkError.isEmpty)
        XCTAssertEqual(model.connectedNetwork, "Home Network")
        model.networkPassword = "example-password"
        model.joinPendingNetwork()
        XCTAssertEqual(model.connectedNetwork, "Office Network")
        XCTAssertTrue(model.joinedNetworks.contains("Office Network"))
        XCTAssertTrue(model.pendingNetwork.isEmpty)
    }
    func testBackForwardAndNewDestinationTruncateHistory() {
        let model = ReplicaModel(defaults: defaults)
        model.open("general"); model.open("general-about"); model.back()
        XCTAssertEqual(model.current.id, "general")
        XCTAssertTrue(model.canForward)
        model.open("appearance")
        XCTAssertFalse(model.canForward)
        model.back(); XCTAssertEqual(model.current.id, "general")
        model.forward(); XCTAssertEqual(model.current.id, "appearance")
    }
    func testSearchFindsNestedControls() {
        let model = ReplicaModel(defaults: defaults)
        model.query = "File Sharing"
        XCTAssertTrue(model.searchResults.contains { $0.0.id == "general-sharing" })
    }
    func testPreferencesSurviveNewSessionAndReset() {
        let model = ReplicaModel(defaults: defaults)
        model.appearance = "Light"
        model.wifi = false
        let reopened = ReplicaModel(defaults: defaults)
        XCTAssertEqual(reopened.appearance, "Light")
        XCTAssertFalse(reopened.wifi)
        reopened.reset()
        XCTAssertEqual(reopened.appearance, "Auto")
        XCTAssertTrue(reopened.wifi)
    }
    func testCatalogHasUniqueIDsAndValidNavigation() {
        let model = ReplicaModel(defaults: defaults)
        XCTAssertGreaterThanOrEqual(model.pages.count, 95)
        XCTAssertEqual(Set(model.pages.map(\.id)).count, model.pages.count)
        let ids = Set(model.pages.map(\.id))
        for row in model.pages.flatMap(\.sections).flatMap(\.rows) where !row.destination.isEmpty { XCTAssertTrue(ids.contains(row.destination), row.destination) }
    }
}
