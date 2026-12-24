import Testing
import Foundation
@testable import comenu

@Suite struct PanelToggleTests {
    private let t0 = Date(timeIntervalSince1970: 1000)

    @Test func iconClickOpensWhenClosed() {
        var toggle = PanelToggle()
        let opens = toggle.shouldOpenOnIconClick(isVisible: false, at: t0)
        #expect(opens)
    }

    @Test func secondIconClickClosesThenNextOpens() {
        var toggle = PanelToggle()
        let whileOpen = toggle.shouldOpenOnIconClick(isVisible: true, at: t0)
        let afterwards = toggle.shouldOpenOnIconClick(isVisible: false, at: t0.addingTimeInterval(1))
        #expect(!whileOpen)
        #expect(afterwards)
    }

    @Test func monitorClosingOnMouseDownDoesNotReopenOnMouseUp() {
        var toggle = PanelToggle()
        toggle.outsideClickClosed(at: t0)
        let sameClick = toggle.shouldOpenOnIconClick(isVisible: false, at: t0.addingTimeInterval(0.1))
        // The guard is spent: the click after that opens normally.
        let next = toggle.shouldOpenOnIconClick(isVisible: false, at: t0.addingTimeInterval(0.2))
        #expect(!sameClick)
        #expect(next)
    }

    @Test func staleOutsideCloseDoesNotBlockOpening() {
        var toggle = PanelToggle()
        toggle.outsideClickClosed(at: t0)
        let opens = toggle.shouldOpenOnIconClick(isVisible: false, at: t0.addingTimeInterval(5))
        #expect(opens)
    }
}
