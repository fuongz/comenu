import AppKit
import SwiftUI

/// Borderless, transparent, non-activating: only the rounded panel drawn by SwiftUI shows.
final class FloatingPanel: NSPanel {
    var onCancel: (() -> Void)?

    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        isOpaque = false
        backgroundColor = .clear
        // The system window shadow draws a thin rim; PanelView paints a soft one instead.
        hasShadow = false
        // Above menus and full-screen apps, on every space.
        level = .popUpMenu
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        isReleasedWhenClosed = false
    }

    /// The window paints nothing; the hosting view's layer is the one rounded,
    /// clipping container, so no layer inside it (glass backdrop, fills) can show
    /// outside the shape. Without this the glass backdrop leaks a square when the
    /// panel is key.
    func install(_ host: NSHostingController<some View>) {
        host.sizingOptions = [.preferredContentSize]
        contentViewController = host
        host.view.wantsLayer = true
        host.view.layer?.cornerRadius = Theme.Radius.panel
        host.view.layer?.cornerCurve = .continuous
        host.view.layer?.masksToBounds = true
    }

    // Key status lets Esc reach us without activating the app.
    override var canBecomeKey: Bool { true }

    override func cancelOperation(_ sender: Any?) { onCancel?() }
}
