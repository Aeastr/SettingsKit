#if os(macOS)
import Foundation
import Observation
import SwiftUI
import XCTest
@testable import SettingsKit

/// Opt in with SETTINGSKIT_PERFORMANCE_TESTS=1 and run with -c release.
/// Each sample constructs declarations, nodes, and a fresh host-local registry.
/// No destination is mounted, and no search or layout runs in these samples.
@MainActor
final class SettingsIndexPerformanceTests: XCTestCase {
    override func setUpWithError() throws {
        guard ProcessInfo.processInfo.environment["SETTINGSKIT_PERFORMANCE_TESTS"] == "1" else {
            throw XCTSkip("Set SETTINGSKIT_PERFORMANCE_TESTS=1 to run indexing benchmarks")
        }
    }

    func testInitialFlat100() { benchmark(shape: .flat, items: 100) }
    func testInitialFlat1000() { benchmark(shape: .flat, items: 1_000) }
    func testInitialFlat10000() { benchmark(shape: .flat, items: 10_000) }
    func testInitialWide1000() { benchmark(shape: .wide, items: 1_000) }
    func testInitialDeep1000() { benchmark(shape: .deep, items: 1_000) }
    func testInitialExcluded1000() { benchmark(shape: .excluded, items: 1_000) }

    func testRepeatedMetadataChanges1000() {
        benchmark(shape: .wide, items: 1_000, updatesPerSample: 20, changesStructure: false)
    }

    func testRepeatedStructuralChanges1000() {
        benchmark(shape: .wide, items: 1_000, updatesPerSample: 20, changesStructure: true)
    }

    func testPartitionedInitialWide1000() { benchmarkEngine(items: 1_000, incremental: false) }
    func testPartitionedInitialWide10000() { benchmarkEngine(items: 10_000, incremental: false) }
    func testIncrementalOnePageOf1000() { benchmarkEngine(items: 1_000, incremental: true) }
    func testIncrementalOnePageOf10000() { benchmarkEngine(items: 10_000, incremental: true) }

    private func benchmarkEngine(items: Int, incremental: Bool) {
        let models = (0..<100).map { _ in IncrementalBenchmarkModel() }
        let counts = IncrementalBenchmarkCounts()
        let content = IncrementalBenchmarkContent(models: models, rowsPerPage: items / 100, counts: counts)
        var samples: [Double] = []
        var update = 0
        var lastItemCount = 0
        let store = SettingsIndexStore()
        if incremental { store.setContent(content.hierarchy) }
        let unchangedBuilds = counts.rows[0, default: 0]
        let options = XCTMeasureOptions()
        options.iterationCount = 10
        measure(metrics: [XCTClockMetric(), XCTMemoryMetric()], options: options) {
            let start = ContinuousClock.now
            autoreleasepool {
                if incremental {
                    models[42].title = "Revision \(update)"
                    store.flushPendingChanges()
                } else {
                    let fresh = SettingsIndexStore()
                    fresh.setContent(content.hierarchy)
                    lastItemCount = countItems(fresh.snapshot.nodes)
                }
            }
            let elapsed = start.duration(to: .now).components
            samples.append(Double(elapsed.seconds) * 1_000 + Double(elapsed.attoseconds) / 1e15)
            update += 1
        }
        if !incremental { XCTAssertEqual(lastItemCount, items) }
        if incremental {
            XCTAssertEqual(counts.rows[0, default: 0], unchangedBuilds)
            XCTAssertEqual(counts.rows[42], (update + 1) * (items / 100))
            XCTAssertEqual(countItems(store.snapshot.nodes), items)
            XCTAssertEqual(store.snapshot.nodes[42].children?.first?.title, "Revision \(update - 1)")
        }
        let report: [String: Any] = ["test": name, "shape": "partitioned-wide", "items": items,
                                   "updatesPerSample": 1, "incremental": incremental,
                                   "millisecondsPerBuild": samples]
        do {
            let data = try JSONSerialization.data(withJSONObject: report, options: [.sortedKeys])
            print("SETTINGSKIT_BENCHMARK " + String(decoding: data, as: UTF8.self))
        } catch { XCTFail("Could not serialize benchmark samples: \(error)") }
    }

    private func benchmark(shape: IndexBenchmarkShape, items: Int,
                           updatesPerSample: Int = 1, changesStructure: Bool = false) {
        let preflightRegistry = SettingsNodeViewRegistry()
        let preflight = IndexBenchmarkContainer(shape: shape, items: items, update: 0)
            .settingsBody.makeNodes(in: SettingsContentScope(registry: preflightRegistry))
        guard countItems(preflight) == items else {
            XCTFail("Benchmark fixture did not index all declared controls")
            return
        }
        XCTAssertEqual(countIncludedItems(preflight), shape == .excluded ? items / 2 : items)
        preflightRegistry.clear()

        var samples: [Double] = []
        var builds = 0
        var lastItemCount = 0
        let options = XCTMeasureOptions()
        options.iterationCount = 10
        measure(metrics: [XCTClockMetric(), XCTMemoryMetric()], options: options) {
            let start = ContinuousClock.now
            for update in 0..<updatesPerSample {
                autoreleasepool {
                    let itemCount = changesStructure && update.isMultiple(of: 2) ? items / 2 : items
                    let fixture = IndexBenchmarkContainer(shape: shape, items: itemCount, update: update)
                    let registry = SettingsNodeViewRegistry()
                    let nodes = fixture.settingsBody.makeNodes(in: SettingsContentScope(registry: registry))
                    // Consume output to keep optimized builds honest. Visit the
                    // metadata as a real consumer does, without resolving views.
                    lastItemCount = countItems(nodes)
                    builds += 1
                    withExtendedLifetime(registry) {}
                }
            }
            let elapsed = start.duration(to: .now).components
            samples.append((Double(elapsed.seconds) * 1_000 + Double(elapsed.attoseconds) / 1e15)
                           / Double(updatesPerSample))
        }
        XCTAssertEqual(lastItemCount, items)
        XCTAssertGreaterThanOrEqual(builds, options.iterationCount * updatesPerSample)
        // Machine-readable samples complement XCTest's clock and physical-memory
        // metrics. Values are per build, including traversal and teardown.
        let report: [String: Any] = [
            "test": name, "shape": shape.rawValue, "items": items,
            "updatesPerSample": updatesPerSample, "millisecondsPerBuild": samples
        ]
        do {
            let data = try JSONSerialization.data(withJSONObject: report, options: [.sortedKeys])
            print("SETTINGSKIT_BENCHMARK " + String(decoding: data, as: UTF8.self))
        } catch {
            XCTFail("Could not serialize benchmark samples: \(error)")
        }
    }
}

@MainActor @Observable
private final class IncrementalBenchmarkModel {
    var title = "Controls"
}

@MainActor
private final class IncrementalBenchmarkCounts {
    var rows: [Int: Int] = [:]
    func record(_ page: Int) { rows[page, default: 0] += 1 }
}

@MainActor
private struct IncrementalBenchmarkContent {
    let models: [IncrementalBenchmarkModel]
    let rowsPerPage: Int
    let counts: IncrementalBenchmarkCounts

    // Return built-in composition directly to test the engine's fine boundaries.
    var hierarchy: some SettingsContent {
        ForEach(0..<100, id: \.self) { page in
            SettingsPage("Page \(page)") {
                SettingsSection(models[page].title) {
                    ForEach(0..<rowsPerPage, id: \.self) { row in
                        let _ = counts.record(page)
                        Toggle("Value", isOn: .constant(false))
                            .indexed("Setting \(row)", tags: ["preferences"], id: "item-\(row)")
                    }
                }.settingsID("section")
            }.settingsID("page-\(page)")
        }
    }
}

private enum IndexBenchmarkShape: String { case flat, wide, deep, excluded }

private struct IndexBenchmarkContainer: SettingsContainer {
    let shape: IndexBenchmarkShape
    let items: Int
    let update: Int
    var body: some View { EmptyView() }

    var settingsBody: some SettingsContent {
        switch shape {
        case .flat:
            SettingsPage("All Settings \(update)") {
                BenchmarkRows(range: 0..<items, update: update)
            }.settingsID("root")
        case .wide, .excluded:
            ForEach(0..<100, id: \.self) { page in
                BenchmarkPage(page: page, items: items, update: update,
                              excluded: shape == .excluded && page.isMultiple(of: 2))
            }
        case .deep:
            BenchmarkLevel(depth: 20, items: items, update: update)
        }
    }
}

private struct BenchmarkPage: SettingsContent {
    let page: Int
    let items: Int
    let update: Int
    let excluded: Bool

    @SettingsContentBuilder
    var body: some SettingsContent {
        if excluded { content.unindexed() }
        else { content }
    }

    private var content: some SettingsContent {
        SettingsPage("Page \(page) update \(update)") {
            SettingsSection("Controls") {
                BenchmarkRows(range: (page * items / 100)..<((page + 1) * items / 100), update: update)
            }
        }.settingsID("page-\(page)")
    }
}

private struct BenchmarkRows: SettingsContent {
    let range: Range<Int>
    let update: Int

    var body: some SettingsContent {
        ForEach(range, id: \.self) { index in
            Toggle("Setting \(index)", isOn: .constant(false))
                .indexed("Setting \(index)", tags: ["preferences", "term \(update)"], id: "item-\(index)")
        }
    }
}

private struct BenchmarkLevel: SettingsContent {
    let depth: Int
    let items: Int
    let update: Int

    var body: some SettingsContent {
        SettingsPage("Level \(depth)") {
            if depth == 0 {
                BenchmarkRows(range: 0..<items, update: update)
            } else {
                BenchmarkLevel(depth: depth - 1, items: items, update: update)
            }
        }
    }
}

private func countItems(_ nodes: [SettingsNode]) -> Int {
    nodes.reduce(0) { $0 + ($1.isGroup ? countItems($1.children ?? []) : 1) }
}
private func countIncludedItems(_ nodes: [SettingsNode]) -> Int {
    nodes.reduce(0) { total, node in
        guard node.isIncludedInSearch else { return total }
        return total + (node.isGroup ? countIncludedItems(node.children ?? []) : 1)
    }
}
#endif
