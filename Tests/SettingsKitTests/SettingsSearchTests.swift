import XCTest
import SwiftUI
@testable import SettingsKit

final class SettingsSearchTests: XCTestCase {
    @MainActor
    func testSameNamedDynamicRowsKeepTheirOwnIdentity() throws {
        let group = SettingsGroup("Activity", .inline) {
            Text("Yesterday").indexed("Upload", tags: [], id: "yesterday")
            Text("Today").indexed("Upload", tags: [], id: "today")
        }
        let node = try XCTUnwrap(group.makeNodes().first)
        XCTAssertNotEqual(node.children?[0].id, node.children?[1].id)
        XCTAssertEqual(DefaultSettingsSearch().search(nodes: [node], query: "upload").count, 2)
    }

    @MainActor
    func testRepeatedPageAndControlTitlesHavePathScopedIdentity() throws {
        let hierarchy = SettingsGroup("Root") {
            SettingsGroup("iCloud") {
                SettingsGroup("Status", .inline) { Text("Cloud").indexed("State") }
            }
            SettingsGroup("Image Search") {
                SettingsGroup("Status", .inline) { Text("Images").indexed("State") }
            }
        }
        let root = try XCTUnwrap(hierarchy.makeNodes().first)
        let pages = try XCTUnwrap(root.children)
        let firstSection = try XCTUnwrap(pages[0].children?.first)
        let secondSection = try XCTUnwrap(pages[1].children?.first)
        XCTAssertNotEqual(firstSection.id, secondSection.id)
        XCTAssertNotEqual(firstSection.children?.first?.id, secondSection.children?.first?.id)
        let repeated = try XCTUnwrap(hierarchy.makeNodes().first)
        XCTAssertEqual(repeated.children?[0].children?.first?.id, firstSection.id)
        XCTAssertEqual(DefaultSettingsSearch().search(nodes: [root], query: "state").count, 2)
    }

    @MainActor
    func testExplicitIdentityDistinguishesSameNamedSiblings() throws {
        let hierarchy = SettingsGroup("Stickers") {
            SettingsGroup("Photo") { Text("First").indexed("Filename") }.settingsID("first")
            SettingsGroup("Photo") { Text("Second").indexed("Filename") }.settingsID("second")
        }
        let children = try XCTUnwrap(hierarchy.makeNodes().first?.children)
        XCTAssertNotEqual(children[0].id, children[1].id)
        XCTAssertNotEqual(children[0].children?.first?.id, children[1].children?.first?.id)
    }

    @MainActor
    func testContentGroupsUseSemanticIdentityInsteadOfArrayPosition() {
        let general = SettingsContentGroup([
            SettingsGroup("General", .inline) { EmptyView() }
        ])
        let style = SettingsContentGroup([
            SettingsGroup("Style", .inline) { EmptyView() }
        ])
        let repeatedGeneral = SettingsContentGroup([
            SettingsGroup("General", .inline) { EmptyView() }
        ])

        let generalID = general.renderItems[0].id
        let styleID = style.renderItems[0].id
        let repeatedGeneralID = repeatedGeneral.renderItems[0].id

        XCTAssertNotEqual(generalID, styleID)
        XCTAssertEqual(generalID, repeatedGeneralID)
    }

    @MainActor
    func testGroupSystemImageIsPreservedForNavigationAndSearch() throws {
        let group = SettingsGroup("Timetable", systemImage: "calendar") {
            EmptyView()
        }

        let node = try XCTUnwrap(group.makeNodes().first)
        let configuration = node.asGroupConfiguration()

        XCTAssertEqual(node.systemImage, "calendar")
        XCTAssertEqual(configuration.systemImage, "calendar")
    }

    @MainActor
    func testNavigationGroupsCanNestToThreeLevels() throws {
        let hierarchy = SettingsGroup("General") {
            SettingsGroup("Software Update") {
                SettingsGroup("Advanced Update Options") {
                    EmptyView()
                }
            }
        }

        let general = try XCTUnwrap(hierarchy.makeNodes().first)
        let softwareUpdate = try XCTUnwrap(general.children?.first)
        let advancedOptions = try XCTUnwrap(softwareUpdate.children?.first)

        XCTAssertEqual(general.title, "General")
        XCTAssertEqual(softwareUpdate.title, "Software Update")
        XCTAssertEqual(advancedOptions.title, "Advanced Update Options")
        XCTAssertEqual(
            [general, softwareUpdate, advancedOptions].map(\.presentation),
            [.navigation, .navigation, .navigation]
        )
    }

    @MainActor
    func testSearchDestinationDefersRegisteredContentUntilPresentation() {
        let id = UUID()
        let registry = SettingsNodeViewRegistry()
        var resolutionCount = 0

        registry.register(id: id) {
            resolutionCount += 1
            return AnyView(Text("Live destination"))
        }

        let node = SettingsNode.group(
            id: id,
            title: "General",
            tags: [],
            presentation: .navigation,
            children: []
        )

        _ = node.asGroupConfiguration(registry: registry)

        XCTAssertEqual(resolutionCount, 0)
    }

}
