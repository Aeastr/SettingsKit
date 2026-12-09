import SwiftUI

#if os(macOS)
import AppKit
#endif

extension View {
    /// Keep the native divider and the SwiftUI column on the same width range.
    @ViewBuilder
    func demoSidebarWidth(min minimum: CGFloat, ideal: CGFloat, max maximum: CGFloat) -> some View {
        #if os(macOS)
        navigationSplitViewColumnWidth(min: minimum, ideal: ideal, max: maximum)
            .background {
                SidebarWidthProbe(minimum: minimum, ideal: ideal, maximum: maximum)
                    .allowsHitTesting(false)
            }
        #else
        self
        #endif
    }
}

#if os(macOS)
private struct SidebarWidthProbe: NSViewRepresentable {
    let minimum: CGFloat
    let ideal: CGFloat
    let maximum: CGFloat

    func makeNSView(context: Context) -> SidebarConstraintView { SidebarConstraintView() }

    func updateNSView(_ view: SidebarConstraintView, context: Context) {
        view.minimum = minimum
        view.ideal = ideal
        view.maximum = maximum
        view.applyWidths()
    }
}

/// SwiftUI's content frame does not bound the native split item's divider.
/// Use the containing AppKit controller's public thickness constraints instead.
private final class SidebarConstraintView: NSView {
    var minimum: CGFloat = 220
    var ideal: CGFloat = 240
    var maximum: CGFloat = 300
    private var appliedInitialWidth = false

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        DispatchQueue.main.async { [weak self] in self?.applyWidths() }
    }

    override func layout() {
        super.layout()
        applyWidths()
    }

    func applyWidths() {
        var ancestor: NSView? = self
        while let view = ancestor {
            if let split = view as? NSSplitView,
               let controller = split.delegate as? NSSplitViewController {
                applyWidths(to: controller)
                return
            }
            ancestor = view.superview
        }
        guard let root = window?.contentViewController,
              let controller = containingSplitView(in: root)
        else { return }
        applyWidths(to: controller)
    }

    private func applyWidths(to controller: NSSplitViewController) {
        guard
              let index = controller.splitViewItems.firstIndex(where: { isDescendant(of: $0.viewController.view) })
        else { return }

        let item = controller.splitViewItems[index]
        if item.minimumThickness != minimum { item.minimumThickness = minimum }
        if item.maximumThickness != maximum { item.maximumThickness = maximum }

        if !appliedInitialWidth, controller.splitView.bounds.width > 0,
           index < controller.splitViewItems.count - 1 {
            appliedInitialWidth = true
            controller.splitView.setPosition(ideal, ofDividerAt: index)
        }
    }

    private func containingSplitView(in controller: NSViewController) -> NSSplitViewController? {
        if let split = controller as? NSSplitViewController,
           split.splitViewItems.contains(where: { isDescendant(of: $0.viewController.view) }) {
            return split
        }
        for child in controller.children {
            if let split = containingSplitView(in: child) { return split }
        }
        return nil
    }
}
#endif
