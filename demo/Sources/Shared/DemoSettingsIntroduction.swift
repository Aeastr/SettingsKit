import SwiftUI
import SettingsKit

/// An app-owned view composed into settings without adding search metadata.
struct DemoSettingsIntroduction: View {
    let title: String
    let summary: String
    let symbol: String
    var color: Color = .indigo

    var body: some View {
        #if os(watchOS)
        EmptyView()
        #else
        Section {
            VStack(alignment: .leading, spacing: 12) {
                DemoSettingsIcon(symbol: symbol, color: color, size: iconSize)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                    Text(summary)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(DemoIntroductionObserver())
            .listRowInsets(EdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16))
        }
        #endif
    }

    private var iconSize: CGFloat {
        #if os(macOS)
        40
        #else
        60
        #endif
    }
}

struct DemoSettingsIcon: View {
    let symbol: String
    let color: Color
    var size: CGFloat = 28

    static func color(for symbol: String) -> Color {
        switch symbol {
        case "person.crop.circle", "hand.raised": .blue
        case "icloud": .cyan
        case "calendar", "checklist": .orange
        case "timer", "moon": .purple
        case "waveform": .green
        case "paintpalette": .indigo
        case "bell.badge": .red
        default: .gray
        }
    }

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.52, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(color.gradient, in: .rect(cornerRadius: size * 0.25))
            .accessibilityHidden(true)
    }
}

/// Ordinary SwiftUI preferences connect the custom row to the app's page shell.
/// A false value also covers pages without an introduction.
struct DemoIntroductionVisibilityKey: PreferenceKey {
    static let defaultValue = false

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        let next = nextValue()
        value = value || next
    }
}

private struct DemoIntroductionObserver: ViewModifier {
    @State private var isVisible = true

    @ViewBuilder
    func body(content: Content) -> some View {
        #if os(iOS)
        if #available(iOS 18.0, *) {
            content
                .onScrollVisibilityChange(threshold: 0.01) { isVisible = $0 }
                .preference(key: DemoIntroductionVisibilityKey.self, value: isVisible)
        } else {
            content
        }
        #else
        content
        #endif
    }
}
