import Foundation
import Observation
import SwiftUI
import SettingsKit

struct ReplicaRow: Codable, Identifiable {
    var id: String
    var kind: String
    var label: String
    var value: String
    var enabled: Bool
    var initial: Bool
    var options: [String]
    var destination: String
}

struct ReplicaSection: Codable {
    var title: String
    var rows: [ReplicaRow]
}

struct ReplicaPage: Codable, Identifiable {
    var id: String
    var title: String
    var parent: String
    var symbol: String
    var sections: [ReplicaSection]
    var searchID: UUID { Self.uuid(id) }

    static func uuid(_ text: String) -> UUID {
        // Stable local identity, independent of process-randomized Hasher.
        var a: UInt64 = 14695981039346656037
        var b: UInt64 = 1099511628211
        for byte in text.utf8 { a = (a ^ UInt64(byte)) &* 1099511628211; b = (b &+ UInt64(byte)) &* 14695981039346656037 }
        let hex = String(format: "%016llx%016llx", a, b)
        let chars = Array(hex)
        return UUID(uuidString: [String(chars[0..<8]), String(chars[8..<12]), String(chars[12..<16]), String(chars[16..<20]), String(chars[20..<32])].joined(separator: "-"))!
    }
}

@MainActor @Observable
final class ReplicaModel {
    let pages: [ReplicaPage]
    private let defaults: UserDefaults
    var values: [String: String] { didSet { defaults.set(values, forKey: "values") } }
    var history = ["wi-fi"]
    var historyIndex = 0
    var query = ""
    var sheet: ReplicaPage?
    var pendingNetwork = ""
    var networkPassword = ""
    var networkError = ""
    var joinedNetworks = ["Home Network"]
    var connectedNetwork = "Home Network"
    var bluetoothConnections: Set<String> = []
    var message = ""
    var selectedTab = ""

    init(defaults: UserDefaults = UserDefaults.standard, pages: [ReplicaPage]? = nil) {
        self.defaults = defaults
        if let pages { self.pages = pages } else {
            let url = Bundle.module.url(forResource: "Catalog", withExtension: "json")!
            do { self.pages = try JSONDecoder().decode([ReplicaPage].self, from: Data(contentsOf: url)) }
            catch { fatalError("The bundled settings catalog could not be loaded: \(error)") }
        }
        values = defaults.dictionary(forKey: "values") as? [String: String] ?? [:]
        if !bool("wifi", fallback: true) { connectedNetwork = "" }
    }

    var current: ReplicaPage { pages.first { $0.id == history[historyIndex] } ?? pages[0] }
    var sidebarPages: [ReplicaPage] { pages.filter { $0.parent.isEmpty } }
    var rootTitle: String { current.parent.isEmpty ? current.title : current.parent }
    var canBack: Bool { historyIndex > 0 }
    var canForward: Bool { historyIndex + 1 < history.count }
    var wifi: Bool { get { bool("wifi", fallback: true) } set { setBool("wifi", newValue); if !newValue { connectedNetwork = ""; setBool("vpn", false) } else { connectedNetwork = joinedNetworks.first ?? "" } } }
    var bluetooth: Bool { get { bool("bluetooth", fallback: true) } set { setBool("bluetooth", newValue); if !newValue { bluetoothConnections.removeAll() } } }
    var online: Bool { wifi && !connectedNetwork.isEmpty }
    var appearance: String { get { values["appearance"] ?? "Auto" } set { values["appearance"] = newValue } }
    var colorScheme: ColorScheme? { appearance == "Dark" ? .dark : appearance == "Light" ? .light : nil }
    var accent: Color { switch values["accent"] { case "Purple": .purple; case "Pink": .pink; case "Red": .red; case "Orange": .orange; case "Yellow": .yellow; case "Green": .green; case "Graphite": .gray; default: .blue } }

    func open(_ id: String) {
        guard pages.contains(where: { $0.id == id }), id != current.id else { return }
        history = Array(history.prefix(historyIndex + 1)) + [id]
        historyIndex = history.count - 1
        selectedTab = ""
    }
    func back() { if canBack { historyIndex -= 1; selectedTab = "" } }
    func forward() { if canForward { historyIndex += 1; selectedTab = "" } }
    func bool(_ key: String, fallback: Bool = false) -> Bool { values[key].map { $0 == "true" } ?? fallback }
    func setBool(_ key: String, _ value: Bool) { values[key] = String(value) }
    func toggleBinding(_ key: String, fallback: Bool = false) -> Binding<Bool> {
        Binding(get: { self.bool(key, fallback: fallback) }, set: { self.setBool(key, $0) })
    }
    func textBinding(_ key: String, fallback: String = "") -> Binding<String> {
        Binding(get: { self.values[key] ?? fallback }, set: { self.values[key] = $0 })
    }
    func numberBinding(_ key: String, fallback: Double = 0.5) -> Binding<Double> {
        Binding(get: { self.values[key].flatMap(Double.init) ?? fallback }, set: { self.values[key] = String($0) })
    }
    func connect(_ network: String) {
        guard wifi else { return }
        connectedNetwork = network
        if !joinedNetworks.contains(network) { joinedNetworks.append(network) }
        pendingNetwork = ""; networkPassword = ""; networkError = ""
    }
    func joinPendingNetwork() {
        guard networkPassword.count >= 8 else { networkError = "Enter a password with at least 8 characters."; return }
        connect(pendingNetwork)
    }
    func reset() {
        values = [:]; connectedNetwork = "Home Network"; joinedNetworks = ["Home Network"]
        bluetoothConnections = []; history = ["wi-fi"]; historyIndex = 0; query = ""
    }

    // SettingsKit supplies ranked page and control search; UI remains app-owned.
    var searchResults: [(ReplicaPage, String)] {
        guard !query.isEmpty else { return [] }
        let nodes: [SettingsNode] = pages.map { page in
            .group(id: page.searchID, title: page.title, systemImage: page.symbol, tags: [page.parent], presentation: .navigation,
                   children: page.sections.flatMap(\.rows).map { .item(id: ReplicaPage.uuid($0.id), title: $0.label, tags: [$0.value], searchable: true) })
        }
        return DefaultSettingsSearch().search(nodes: nodes, query: query).prefix(60).compactMap { result in
            let id = result.destination.pageIDs.first
            guard let page = pages.first(where: { $0.searchID == id }) else { return nil }
            return (page, result.entry.searchTitle)
        }
    }
}
