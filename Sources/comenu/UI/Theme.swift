import SwiftUI
import AppKit

/// The only place with raw numbers. Views read tokens from here.
/// Colours adapt to the system light/dark appearance.
enum Theme {
    enum Space {
        static let hair: CGFloat = 2
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 12
        static let l: CGFloat = 16
    }
    enum Size {
        static let panelWidth: CGFloat = 340
        static let tileHeight: CGFloat = 104
        static let tileIcon: CGFloat = 22
        static let sectionIcon: CGFloat = 10
        /// Space between the status item and the panel, and to the screen edge.
        static let panelGap: CGFloat = 6
        static let screenMargin: CGFloat = 8
        /// Points; the PNG is drawn at twice this for Retina.
        static let menuBarGlyph: CGFloat = 18
        static let headerMark: CGFloat = 18
        static let borderWidth: CGFloat = 1
        static let rimWidth: CGFloat = 1
        static let switchWidth: CGFloat = 38
        static let switchHeight: CGFloat = 22
        static let switchKnobInset: CGFloat = 2
        static let noteLines = 3
    }
    enum Radius {
        static let panel: CGFloat = 22
        static let card: CGFloat = 18
        static let chip: CGFloat = 8
    }
    enum Panel {
        /// Where along the diagonal (0 = top-left, 1 = bottom-right) the rim fades to faint and back.
        static let rimFadeStart = 0.25
        static let rimFadeEnd = 0.75
        /// One-line switch: true = Liquid Glass background, false = flat fill.
        static let usesGlass = true
    }
    enum Grid {
        /// Cards per row; raise it when features get compact enough to pair up.
        static let columns = 2
    }
    enum Font {
        static let appName = SwiftUI.Font.system(.headline, weight: .semibold)
        static let title = SwiftUI.Font.system(.body, weight: .semibold)
        static let subtitle = SwiftUI.Font.system(.subheadline)
        static let section = SwiftUI.Font.system(.caption2, design: .monospaced, weight: .medium)
        static let chip = SwiftUI.Font.system(.caption, weight: .medium)
        static let caption = SwiftUI.Font.caption
    }
    enum Tone {
        static let primary = SwiftUI.Color.primary
        static let secondary = SwiftUI.Color.secondary
        static let panelFill = dynamic(light: 0.95, dark: 0.12)
        static let tileFill = dynamic(light: 1.0, dark: 0.18).opacity(0.9)
        static let tileBorder = SwiftUI.Color.primary.opacity(0.10)
        static let chipFill = SwiftUI.Color.primary.opacity(0.08)
        static let switchOff = SwiftUI.Color.primary.opacity(0.2)
        static let knob = SwiftUI.Color.white
        static let hoverWash = SwiftUI.Color.primary.opacity(0.05)
        static let pressedWash = SwiftUI.Color.primary.opacity(0.10)
        static let hairline = SwiftUI.Color.primary.opacity(0.15)
        /// The one colour in the UI: system green marks the switch "on". Off stays grey.
        static let on = SwiftUI.Color.green
        static let lockedOpacity = 0.5

        /// Glass rim: catches light at the top-left and bottom-right corners, faint between.
        /// Light mode needs a darker rim to show on a white page; dark mode a lighter one.
        static let rimBright = adaptive(light: NSColor(white: 0, alpha: 0.30), dark: NSColor(white: 1, alpha: 0.55))
        static let rimFaint = adaptive(light: NSColor(white: 0, alpha: 0.07), dark: NSColor(white: 1, alpha: 0.10))

        private static func adaptive(light: NSColor, dark: NSColor) -> SwiftUI.Color {
            SwiftUI.Color(nsColor: NSColor(name: nil) { appearance in
                appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
            })
        }

        private static func dynamic(light: CGFloat, dark: CGFloat) -> SwiftUI.Color {
            SwiftUI.Color(nsColor: NSColor(name: nil) { appearance in
                appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? NSColor(white: dark, alpha: 1) : NSColor(white: light, alpha: 1)
            })
        }
    }
}

/// Timings that are behaviour, not looks.
enum AppTiming {
    static let settle: Duration = .milliseconds(400)
    static let settleChecks = 4
}
