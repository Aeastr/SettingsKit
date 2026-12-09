import SwiftUI

/// A settings hierarchy with an app-owned root view.
/// Implement `body` using ``SettingsHost`` to own navigation and layout.
public protocol SettingsContainer: View {
    /// The concrete settings content produced by this container.
    associatedtype SettingsBody: SettingsContent

    /// The root settings hierarchy.
    @SettingsContentBuilder
    var settingsBody: SettingsBody { get }
}
