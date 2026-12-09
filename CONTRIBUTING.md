# Contributing to SettingsKit

Keep changes focused on SettingsKit’s hierarchy, indexing, and search runtime. App navigation, appearance, values, and persistence belong to consuming apps; demonstrate those choices in the demo.

## Making a change

Use a short-lived branch from `main`, named `<type>/<short-description>`, such as `fix/search-ranking` or `chore/release-4.0.0`. Never use an agent-branded prefix. Inspect existing edits before branching or staging and preserve unrelated work.

Use Conventional Commit syntax for PR titles and final squash commits: `fix(search): preserve live bindings`. Add `!` for a breaking change and explain the impact under `BREAKING CHANGE:` in the final commit body.

Include related examples and documentation. Keep the README short, task guidance in DocC, and API contracts beside declarations. Code comments should explain reasons and invariants. Choose Bug report, Feature request, or Documentation issue in the issue chooser. Use the installed issue and PR templates as useful starting points, removing irrelevant sections.

## Setup and validation

Use an Apple SDK toolchain with Swift 6.2 or later. `Package.swift` is the source of truth for supported platforms: iOS 17, macOS 14, tvOS 17, watchOS 10, and visionOS 1 or later.

For package changes, run macOS package tests using a dedicated build directory:

```sh
swift test --scratch-path /path/to/agent-owned/SettingsKit-build
```

Use `--filter SettingsSearchTests` or another affected suite for a focused check. A broad API change should cover all package tests and relevant demo consumers. Build the `demo/SettingsKitDemo/SettingsKitDemo.xcodeproj` iOS target for a generic device with signing disabled when the change affects that consumer. Simulator use requires an explicit request for the current task.

For documentation and small cosmetic changes, inspect examples and links and run `git diff --check`. Scale all checks to the change; finish coherent edits before validating and repeat only for failures, further changes, or unresolved concerns.

Coordinate conflicting builds with an atomic lock scoped to the checkout and shared outputs, recording the task and owning process. Independent projects may validate concurrently. Keep one reusable agent-owned build directory per checkout/toolchain, separate from interactive Xcode data. Before heavy validation, check available space; below 20 GB, reclaim only verified unused agent-owned outputs or report the blocker. Clean disposable task-owned outputs after their processes finish, preserving useful evidence and user data.

## Indexing performance

Run the opt-in macOS benchmarks in an optimized build, with other work in this checkout idle:

```sh
SETTINGSKIT_PERFORMANCE_TESTS=1 swift test -c release \
  --scratch-path /path/to/agent-owned/SettingsKit-build \
  --filter SettingsIndexPerformanceTests
```

The regular test run skips this suite. To run benchmarks and functional tests together, omit `--filter`. Use the same machine, toolchain, configuration, and power conditions when comparing a change to its base. Run each revision separately with the same scratch path and retain the logs. XCTest performance baselines can be set in Xcode for a stable runner; the package does not impose a universal millisecond threshold across different computers.

The reference traversal cases measure 100, 1,000, and 10,000 indexed controls, plus 1,000-control wide, 21-page-deep, and half-excluded hierarchies. Repeated full-traversal cases rebuild 20 times per sample, changing titles and terms or alternating between 500 and 1,000 controls. These cases call `makeNodes(in:)` directly with fresh registries; they measure full traversal cost separately from the incremental engine.

The engine cases measure initial construction of 100-page trees containing 1,000 or 10,000 controls, and changing one page’s section title in an already-built tree of each size. Each affected page contains 10 or 100 controls respectively. The incremental sample changes an observable value and drains pending branch work synchronously, including affected declarations, registry replacement, ancestor aggregation, and snapshot publication. It verifies that an untouched page’s row builders never run again and that the changed page’s builders run once per sample. Framework scheduling latency is excluded. Initial engine measurements include the complete branch tree’s construction and teardown. Excluded controls still participate in indexing and registration so ordinary navigation remains available.

Each case takes ten XCTest measurements after its framework-managed warm-up. `XCTClockMetric` reports elapsed time and `XCTMemoryMetric` reports physical memory metrics for the measured interval. Memory figures reflect the test process and allocator; they are not allocation counts. Use Instruments Allocations and Time Profiler with a consuming app to locate allocation churn and main-thread hotspots when a case regresses.

Each `SETTINGSKIT_BENCHMARK` log line also contains JSON with per-build elapsed samples in milliseconds. Full-traversal samples include declaration construction, metadata and registry creation, an output-count traversal, and teardown. Engine samples carry `shape: "partitioned-wide"` and an `incremental` flag to distinguish fresh construction from affected-branch updates. Repeated full-traversal samples divide the batch duration by 20, so they describe average rebuild cost within each batch, not the slowest individual update. The first recorded invocation may be XCTest's warm-up; discard that sample when summarizing steady-state results. Initial-build cases use fresh declarations and registries on every invocation, with frameworks already loaded; application launch is a separate measurement.

The benchmarks deliberately leave out SwiftUI mounting, layout, drawing, query matching, and run-loop scheduling. `SettingsHostUpdatesTests` exercises the mounted SwiftUI update path separately and checks that query, navigation, and reveal updates reuse an index and that an unchanged page builder stays cached. `SettingsIncrementalIndexTests` checks branch isolation, conditional dependencies, custom semantic hooks, exclusions, registration removal, and lifecycle. Profile those complete user flows on the intended hardware before choosing a response-time budget for a large settings screen.

## Pull requests

Target `main`. Explain the problem, resulting behavior, compatibility impact, and migration if needed. State the checks actually run, their results, and skipped checks. Source inspection alone does not establish build or runtime correctness. Keep small descriptions concise; use a draft for unfinished work.

## Releases

SettingsKit is a source Swift package whose version comes from an unprefixed Git tag, such as `3.1.0`. It has no version constant in `Package.swift`. GitHub Releases holds release history; migration guides live in DocC.

Version **4.0.0** removes both styling systems and the implicit container presentation. See [Migrating to version 4](Sources/SettingsKit/SettingsKit.docc/Essentials/MigratingToVersion4.md).

Before publishing:

1. Fetch tags and inspect the full diff from the last applicable stable release, including requirements, behavior, and extension points.
2. Verify documentation, demo usage, and migration against the intended API.
3. Select the exact merged commit and record checks that cover that revision. Resolve validation blockers before publication.
4. Confirm `4.0.0` and `v4.0.0` are unused locally and remotely. Follow the existing unprefixed spelling.
5. Create the annotated tag on that verified commit, push that single tag, and publish notes against it.
6. Check that the release page, tag commit, and consumer package resolution agree.

Release notes should explain the move to app-owned presentation, list removals, link migration, and state unchanged minimum requirements. Note the source and documentation cleanup where useful. A tag can make a source package installable before its release page is published.

Merging and publication are separate steps. Published tags are never moved or reused; corrections receive a new version. Inspect repository automation before assuming a push has no publication effects. No maintained older release line or support period is established here.
