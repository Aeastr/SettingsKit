/// A visit records the complete navigation location, rather than just a page.
struct SettingsNavigationHistory<Location: Equatable> {
    private var locations: [Location] = []
    private var position = 0

    init() {}

    init(initialLocation: Location) {
        locations = [initialLocation]
    }

    var current: Location? { locations.isEmpty ? nil : locations[position] }
    var canGoBack: Bool { !locations.isEmpty && position > 0 }
    var canGoForward: Bool { position + 1 < locations.count }

    mutating func record(
        _ location: Location,
        isBackNavigation: Bool = false,
        replacingInitialLocation: Bool = false
    ) {
        guard location != current else { return }
        // A split interface's initial category replaces its empty detail state.
        if replacingInitialLocation, locations.count == 1 {
            locations[0] = location
            return
        }
        // Native Back and swipe navigation leave visited pages available to Forward.
        if isBackNavigation,
           let previous = locations.prefix(position).lastIndex(of: location) {
            position = previous
            return
        }
        if !locations.isEmpty { locations.removeSubrange((position + 1)..<locations.count) }
        locations.append(location)
        position = locations.count - 1
    }

    mutating func goBack() -> Location? {
        guard canGoBack else { return nil }
        position -= 1
        return current
    }

    mutating func goForward() -> Location? {
        guard canGoForward else { return nil }
        position += 1
        return current
    }
}
