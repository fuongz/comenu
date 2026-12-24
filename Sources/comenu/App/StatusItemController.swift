import AppKit
import SwiftUI

/// Status item + floating panel (left click) + native menu (right or control click).
/// Replaces MenuBarExtra, whose window chrome cannot be styled or removed cleanly.
@MainActor
final class StatusItemController: NSObject {
    private let modules: [any FeatureModule]
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let panel = FloatingPanel()
    private var clickMonitor: Any?
    private var toggle = PanelToggle()
    private var spaceObserver: NSObjectProtocol?
    private var resizeObserver: NSObjectProtocol?
    /// Where the panel's top edge sits, so growing or collapsing never moves it.
    private var topEdge: CGFloat = 0

    init(modules: [any FeatureModule]) {
        self.modules = modules
        super.init()

        statusItem.button?.image = MenuBarGlyph.image
        statusItem.button?.target = self
        statusItem.button?.action = #selector(clicked)
        statusItem.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        statusItem.button?.setAccessibilityLabel("comenu")

        // The panel follows the content height as notes appear and disappear.
        panel.install(NSHostingController(rootView: PanelView(modules: modules)))
        panel.onCancel = { [weak self] in self?.close() }

        resizeObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didResizeNotification, object: panel, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.panel.isVisible else { return }
                self.panel.setFrameOrigin(NSPoint(x: self.panel.frame.minX, y: self.topEdge - self.panel.frame.height))
            }
        }

        spaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in MainActor.assumeIsolated { self?.close() } }
    }

    @objc private func clicked() {
        let event = NSApp.currentEvent
        let secondary = event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true
        if secondary {
            close()
            // Real state in the menu: reread first, then show.
            Task {
                for module in modules { await module.refresh() }
                showMenu()
            }
        } else {
            if toggle.shouldOpenOnIconClick(isVisible: panel.isVisible) { open() } else { close() }
        }
    }

    private func showMenu() {
        let menu = NSMenu()
        menu.addItem(ActionMenuItem(title: Copy.menuOpen, symbol: "macwindow") { [weak self] in self?.open() })
        let featureModules = modules.filter(\.showsInMenu)
        if !featureModules.isEmpty { menu.addItem(.separator()) }
        for module in featureModules {
            let card = module.card
            let item = ActionMenuItem(title: card.title, symbol: card.symbol) { card.onChange(!card.isOn) }
            item.state = card.isOn ? .on : .off
            if card.isBusy { item.isEnabled = false }
            // Why it is locked, or the first note (approval needed, failure, ...): never silent.
            if let reason = card.lockedReason ?? card.notes.first { item.subtitle = reason }
            menu.addItem(item)
            if let action = card.action {
                let extra = ActionMenuItem(title: action.title, symbol: "gearshape") { action.run() }
                extra.indentationLevel = 1
                menu.addItem(extra)
            }
        }
        menu.addItem(.separator())
        let quit = NSMenuItem(title: Copy.quit, action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.image = NSImage(systemSymbolName: "rectangle.portrait.and.arrow.right", accessibilityDescription: nil)
        menu.addItem(quit)
        // Attaching the menu only for this click keeps left click free for the panel.
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    private func open() {
        // State may have changed while closed, so reread on every open.
        Task { for module in modules { await module.refresh() } }
        place()
        panel.makeKeyAndOrderFront(nil)
        clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                // The menu bar may deliver clicks on our own icon here too: remember
                // it, so the icon's action doesn't reopen what this click just closed.
                self.toggle.outsideClickClosed()
                self.close()
            }
        }
    }

    private func close() {
        panel.orderOut(nil)
        if let clickMonitor { NSEvent.removeMonitor(clickMonitor) }
        clickMonitor = nil
    }

    /// Top edge just under the status item, on the screen that owns it.
    private func place() {
        guard let button = statusItem.button, let window = button.window else { return }
        let anchor = window.convertToScreen(button.convert(button.bounds, to: nil))
        let screen = window.screen ?? NSScreen.main
        let area = screen?.visibleFrame ?? anchor
        panel.contentViewController?.view.layoutSubtreeIfNeeded()
        let size = panel.contentViewController?.view.fittingSize ?? panel.frame.size
        var x = anchor.midX - size.width / 2
        x = min(max(x, area.minX + Theme.Size.screenMargin), area.maxX - size.width - Theme.Size.screenMargin)
        // With the menu bar auto-hidden, visibleFrame reaches the screen top; anchor still wins.
        let top = min(anchor.minY - Theme.Size.panelGap, screen?.frame.maxY ?? anchor.minY)
        topEdge = top
        panel.setFrame(NSRect(x: x, y: top - size.height, width: size.width, height: size.height), display: true)
    }
}

/// Menu item that runs a closure, so features need no selectors.
final class ActionMenuItem: NSMenuItem {
    private let handler: () -> Void

    init(title: String, symbol: String, handler: @escaping () -> Void) {
        self.handler = handler
        super.init(title: title, action: #selector(run), keyEquivalent: "")
        target = self
        image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
    }

    required init(coder: NSCoder) { fatalError("not used") }

    @objc private func run() { handler() }
}
