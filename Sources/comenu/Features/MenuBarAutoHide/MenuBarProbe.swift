import AppKit

/// Observes whether the menu bar currently reserves screen space. When
/// auto-hide is live the work area reaches the top edge of the screen.
/// It is a heuristic: if it says "not applied" we restart the agent, which is harmless.
protocol MenuBarProbe: Sendable {
    @MainActor func isMenuBarHidden() -> Bool
}

struct ScreenMenuBarProbe: MenuBarProbe {
    @MainActor func isMenuBarHidden() -> Bool {
        guard let screen = NSScreen.screens.first else { return false }
        return screen.frame.maxY - screen.visibleFrame.maxY < 1
    }
}
