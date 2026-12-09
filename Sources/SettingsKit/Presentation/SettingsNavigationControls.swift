import SwiftUI
import Observation

/// Returning destinations share the host's current toolbar state.
@Observable
final class SettingsNavigationVisibility {
    var showsForward = false
}

struct SettingsNavigationActions {
    let canGoBack: Bool
    let canGoForward: Bool
    let goBack: () -> Bool
    let goForward: () -> Bool
    let visibility: SettingsNavigationVisibility

    static var unavailable: Self {
        Self(canGoBack: false, canGoForward: false, goBack: { false }, goForward: { false },
             visibility: SettingsNavigationVisibility())
    }
}

private struct SettingsNavigationActionsKey: EnvironmentKey {
    static var defaultValue: SettingsNavigationActions? { nil }
}

extension EnvironmentValues {
    var settingsNavigationActions: SettingsNavigationActions? {
        get { self[SettingsNavigationActionsKey.self] }
        set { self[SettingsNavigationActionsKey.self] = newValue }
    }
}

public extension View {
    /// Adds standard navigation toolbar controls for the enclosing settings host.
    ///
    /// Apply this to the root screen and each destination inside ``SettingsHost``.
    /// On macOS, Back and Forward replace the native stack Back button and
    /// remain visible but disabled when unavailable. On iOS, native Back and
    /// swipe navigation stay in place. Pass `showsForward: true` to add Forward
    /// at the top leading edge. It appears only when actionable, with animated insertion
    /// and removal that respects Reduce Motion. Forward supports Command-];
    /// the macOS Back button supports Command-[.
    ///
    /// Other platforms can build controls using the presentation context's
    /// ``SettingsPresentationContext/goBack()`` and ``SettingsPresentationContext/goForward()``.
    ///
    /// - Parameter showsForward: Whether to include Forward. Defaults to `true`
    ///   on macOS and `false` on iOS when omitted or `nil`.
    @ViewBuilder
    func settingsNavigationControls(showsForward: Bool? = nil) -> some View {
        #if os(macOS)
        modifier(SettingsNavigationControlsModifier(includesForward: showsForward ?? true))
        #elseif os(iOS)
        if showsForward == true {
            modifier(SettingsNavigationControlsModifier(includesForward: true))
        } else {
            self
        }
        #else
        self
        #endif
    }
}

#if os(macOS) || os(iOS)
private struct SettingsNavigationControlsModifier: ViewModifier {
    let includesForward: Bool
    @Environment(\.settingsNavigationActions) private var actions

    @ViewBuilder
    func body(content: Content) -> some View {
        if let actions {
            content
                #if os(macOS)
                .navigationBarBackButtonHidden()
                #endif
                .toolbar {
                    #if os(macOS)
                    ToolbarItem(placement: .navigation) {
                        ControlGroup {
                            backButton(actions).disabled(!actions.canGoBack)
                            if includesForward {
                                forwardButton(actions).disabled(!actions.canGoForward)
                            }
                        }
                            .controlGroupStyle(.navigation)
                            .labelStyle(.iconOnly)
                    }
                    #else
                    ToolbarItemGroup(placement: .topBarLeading) {
                        if actions.visibility.showsForward { forwardButton(actions).labelStyle(.iconOnly) }
                    }
                    #endif
                }
        } else {
            content
        }
    }

    private func backButton(_ actions: SettingsNavigationActions) -> some View {
        Button("Back", systemImage: "chevron.left") { _ = actions.goBack() }
            .keyboardShortcut("[", modifiers: .command)
            .help("Back")
            .tint(Color.primary)
    }

    private func forwardButton(_ actions: SettingsNavigationActions) -> some View {
        Button("Forward", systemImage: "chevron.right") { _ = actions.goForward() }
            .keyboardShortcut("]", modifiers: .command)
            .help("Forward")
            .tint(Color.primary)
    }
}

#endif
