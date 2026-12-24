/// A titled group of tiles in the panel.
struct CardSection: Hashable {
    let title: String
    let symbol: String

    static let interface = CardSection(title: Copy.sectionInterface, symbol: "macwindow")
    static let startup = CardSection(title: Copy.sectionStartup, symbol: "power")
}

/// What a feature wants drawn. Features describe, the panel draws.
struct CardDescription {
    struct Action {
        let title: String
        let run: @MainActor () -> Void
    }

    let section: CardSection
    let title: String
    /// One short line under the title.
    var subtitle: String?
    /// SF Symbol name for the round button.
    let symbol: String
    /// Short line under the title: on, off or what is missing.
    let state: String
    var detail: String?
    let isOn: Bool
    var isBusy = false
    /// Why the control is locked (e.g. missing permission); also the reason shown in the menu.
    var lockedReason: String?
    var notes: [String] = []
    var action: Action?
    let onChange: @MainActor (Bool) -> Void

}

/// One feature = one module. The panel iterates the list, it never names a feature.
@MainActor
protocol FeatureModule: AnyObject {
    /// Computed from observable state, so views redraw when it changes.
    var card: CardDescription { get }
    /// false = only in the right-click menu.
    var showsInPanel: Bool { get }
    /// false = only in the left-click panel.
    var showsInMenu: Bool { get }
    /// Re-read the real state from macOS.
    func refresh() async
}

extension FeatureModule {
    var showsInPanel: Bool { true }
    var showsInMenu: Bool { true }
}
