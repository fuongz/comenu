import Foundation

/// Decides what a click on the status icon does. The global click monitor sees
/// the same click on mouse-down and closes the panel; the icon's action then runs
/// on mouse-up and must not reopen it.
struct PanelToggle {
    /// Longest gap between that mouse-down close and the icon action of the same click.
    static let sameClickWindow: TimeInterval = 0.35

    private var closedByOutsideClick: Date?

    mutating func outsideClickClosed(at now: Date = Date()) {
        closedByOutsideClick = now
    }

    /// true = open the panel, false = leave it closed (close it if it's open).
    mutating func shouldOpenOnIconClick(isVisible: Bool, at now: Date = Date()) -> Bool {
        defer { closedByOutsideClick = nil }
        if isVisible { return false }
        if let closed = closedByOutsideClick, now.timeIntervalSince(closed) < Self.sameClickWindow { return false }
        return true
    }
}
