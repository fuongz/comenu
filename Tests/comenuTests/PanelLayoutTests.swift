import Testing
import SwiftUI
import AppKit
@testable import comenu

@MainActor final class StaticModule: FeatureModule {
    let card: CardDescription
    init(_ c: CardDescription) { card = c }
    func refresh() async {}
}

@MainActor @Suite struct PanelLayoutTests {
    /// The window is sized from the hosting view, so its width must be exactly the panel's.
    @Test func hostedPanelIsExactlyPanelWidth() {
        let card = CardDescription(section: .interface, title: "t", subtitle: "s", symbol: "power", state: "x", isOn: true, notes: ["a note that wraps over a few lines inside half a tile"], onChange: { _ in })
        let host = NSHostingView(rootView: PanelView(modules: [StaticModule(card)]))
        #expect(host.fittingSize.width == Theme.Size.panelWidth)
    }
}

@MainActor @Suite struct PanelClippingTests {
    /// Regression: the glass backdrop painted a square outside the rounded shape while
    /// the panel was key. The hosting view's layer must be the rounded, clipping container.
    @Test func hostingLayerClipsToRoundedShape() {
        let panel = FloatingPanel()
        panel.install(NSHostingController(rootView: PanelView(modules: [])))
        let layer = panel.contentViewController?.view.layer
        #expect(layer?.masksToBounds == true)
        #expect(layer?.cornerRadius == Theme.Radius.panel)
        #expect(!panel.hasShadow)
        #expect(!panel.isOpaque)
    }
}
