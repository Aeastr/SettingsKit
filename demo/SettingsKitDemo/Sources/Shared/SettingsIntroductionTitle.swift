import SwiftUI

#if os(iOS)
/// Centralizes title presentation without changing the semantic navigation title.
struct SettingsIntroductionTitle: ViewModifier {
    let title: String
    let isVisible: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.demoReducesAnimations) private var reducesAnimations

    func body(content: Content) -> some View {
        content
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .title) {
                    Text(title)
                        .font(.headline)
                        .opacity(isVisible ? 1 : 0)
                        .offset(y: !isVisible && !reduceMotion && !reducesAnimations ? 6 : 0)
                        .animation(reducesAnimations ? nil : .easeInOut(duration: reduceMotion ? 0.15 : 0.22), value: isVisible)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityHidden(!isVisible)
                        .allowsHitTesting(false)
                }
            }
    }
}
#endif
