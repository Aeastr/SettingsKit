# Index Updates

Understand which declarations are reevaluated, which work is reused, and what an index update costs. <doc:SettingsKitArchitecture> introduces automatic updates with a complete settings screen; this article describes how the host performs them.

## Track declarations in separate branches

``SettingsHost`` builds an internal branch tree alongside its ``SettingsNode`` tree. A branch records a declaration, the observable values it reads, and its contribution to the index. Built-in groups, pages, sections, content collections, `ForEach` elements, and metadata modifiers expose their composition to that tree. Each branch evaluates its declaration inside a separate `withObservationTracking` scope. Child evaluation starts after the parent’s scope ends, so a property read only by a child does not become a dependency of its ancestors.

Page and section content builders are deferred until their own indexing branch runs. For example, suppose the app owns this model:

```swift
import Observation

@Observable
final class SearchLabels {
    var accountSearchTitle = "Account Status"
    var notificationSearchTitle = "Delivery Status"
}
```

Inside a container’s `settingsBody`, where `preferences` is that model, declare two pages:

```swift
SettingsPage("Account") {
    Text("Status").indexed(preferences.accountSearchTitle)
}

SettingsPage("Notifications") {
    Text("Delivery").indexed(preferences.notificationSearchTitle)
}
```

Here `accountSearchTitle` is read inside Account’s content builder. Updating that observable property rebuilds Account’s affected branch without evaluating Notifications’ builder again. A `ForEach` content closure also has its own branch for each element, allowing an observable row model to update independently of its siblings.

Observation reports a change before the property setter finishes. The host queues the affected branch, then evaluates pending work on the main actor after the setter. Changes in the same pending batch are combined; when both a parent and its child are dirty, rebuilding the parent covers the child. Shared ancestors are recombined once per batch.

Only affected contributions replace their registrations in the host’s registry. Removed branches release their registrations and ignore obsolete queued notifications. The host rebuilds the metadata arrays along the path to the root, reusing cached declarations and metadata from unchanged siblings, then publishes a coherent snapshot. This aggregation still has a cost proportional to the arrays being combined; a local update is not a constant-time operation.

## Search and navigation reuse the current snapshot

A separate SwiftUI runtime view owns search text, navigation, selected pages, and reveal requests. These interactions use the published snapshot and never ask the branch engine to reevaluate declarations. A non-empty query runs the search implementation against existing metadata. An empty query skips that implementation.

| Change | Work performed |
| --- | --- |
| Edit a value read only by a displayed control or an ordinary child view (for example, discovered printers) | SwiftUI updates that view without refreshing the index. |
| Type or clear a search query | The runtime updates results using the current snapshot; clearing skips search. |
| Navigate or complete a reveal request | The runtime updates interaction state using the current snapshot. |
| Change an observable value read by a page’s content builder or a `ForEach` element | Reevaluate that branch and its descendants, update their registrations, and recombine ancestor metadata. |
| Change a condition or input read directly by `settingsBody` | Reevaluate the root declaration and its descendants. |
| Supply an updated container from a parent view | Start a fresh root declaration, preserving the runtime’s search and navigation state. |

A rebuilt parent supplies new child declarations, so its descendants are reevaluated conservatively. The engine does not compare arbitrary SwiftUI view values or closure captures to guess whether new inputs are equivalent. A change read at the root can therefore still rebuild the whole index. Ordinary SwiftUI parent updates continue to support state and model wrappers that are not observed by `withObservationTracking`.

See <doc:IndexingAndSearch> for a printer discovery example and bundled search snapshots. Search exclusion through `.unindexed()` retains semantic traversal for navigation; a separate ordinary child view keeps display-only list reads outside that traversal.

## Custom semantic content

A custom ``SettingsContent`` implementation may draw a plain SwiftUI layout while its ``SettingsContent/makeNodes(in:)`` hook supplies a different semantic hierarchy. The branch engine calls that hook and treats its entire result as one contribution. Observable values read by the hook are tracked, and changing them reevaluates that contribution while leaving sibling contributions cached. Footer data, search metadata, exclusions, and view registrations still come from the supplied scope.

This also applies to custom types using the default body-forwarding implementation: their complete `makeNodes(in:)` traversal is one branch. Built-in composition outside that hook has finer boundaries. The engine does not replace a customization hook by inspecting the custom view’s visible layout.

## Cost and measurement

Initial indexing visits all declarations and creates the branch tree, observation registrations, metadata, and view registrations on the main actor. Tracking introduces initial time and memory overhead in exchange for reusing unchanged work later. A local update costs the affected subtree’s declaration work plus registry updates and ancestor aggregation. Replacing the root still incurs a complete build. Calling `makeNodes(in:)` directly produces a synchronous full snapshot and does not use the host’s incremental branch engine.

The default search walks searchable metadata and ranks matches for each non-empty query. Reusing the index avoids reconstructing declarations during typing; matching still costs more for larger hierarchies. A custom ``SettingsSearch`` controls its own matching cost.

Keep declaration getters and node-building methods inexpensive and free of loading or actions. Builders may run independently for indexing and displayed SwiftUI content. Load data in your model before declaring settings. Pass bindings to controls when their current values affect only the control. Reading a value in a condition, title, or eagerly constructed label makes it a declaration dependency. Put frequently changing display-only reads in a child view’s `body` to give them that view’s observation scope.

The mounted macOS tests check that search, navigation, and reveal handling reuse the index, that independent page builders stay cached, and that repeated large structural updates replace registrations. Branch tests cover sibling isolation, individual `ForEach` elements, custom semantic hooks, exclusions, conditional dependencies, host isolation, and removed notifications.

The opt-in release benchmarks cover 100–10,000 controls, wide and deep hierarchies, excluded branches, repeated full traversals, initial branch-engine builds, and one-page updates inside 1,000- and 10,000-control trees. Clock and physical-memory metrics distinguish initial tracking overhead from the cost of an incremental update. These measurements exclude SwiftUI layout and query matching. The repository’s contributing guide documents the fixtures, sample format, and comparison procedure.
