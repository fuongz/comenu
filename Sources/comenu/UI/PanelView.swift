import SwiftUI
import AppKit

/// One solid rounded panel (follows system light/dark): header, then sections of tiles.
struct PanelView: View {
    let modules: [any FeatureModule]
    let mark: NSImage
    let facts: [String]
    @Environment(\.isStaticRender) private var isStaticRender

    /// `mark` and `facts` default to the running app's; README renders pass their own.
    init(modules: [any FeatureModule], mark: NSImage = MenuBarGlyph.image, facts: [String] = PanelView.facts(appVersion: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String)) {
        self.modules = modules
        self.mark = mark
        self.facts = facts
    }

    /// Real facts only: the macOS version and the app version when known.
    static func facts(appVersion: String?) -> [String] {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        var list = ["macOS \(v.majorVersion).\(v.minorVersion).\(v.patchVersion)"]
        if let appVersion { list.append("v\(appVersion)") }
        return list
    }

    /// Cards of the visible modules, grouped by section in first-seen order.
    private var sections: [(section: CardSection, rows: [[CardDescription]])] {
        var order: [CardSection] = []
        var grouped: [CardSection: [CardDescription]] = [:]
        for card in modules.filter(\.showsInPanel).map(\.card) {
            if grouped[card.section] == nil { order.append(card.section) }
            grouped[card.section, default: []].append(card)
        }
        return order.map { ($0, Self.rows(grouped[$0] ?? [])) }
    }

    /// Tiles always pair up at half width; notes only make a tile taller.
    private static func rows(_ cards: [CardDescription]) -> [[CardDescription]] {
        var rows: [[CardDescription]] = []
        for card in cards {
            if let last = rows.last, last.count < Theme.Grid.columns {
                rows[rows.count - 1].append(card)
            } else {
                rows.append([card])
            }
        }
        return rows
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.m) {
            header
            ForEach(sections, id: \.section) { group in
                CollapsibleSection(section: group.section) {
                    ForEach(group.rows.indices, id: \.self) { r in
                        // Same-row tiles share the tallest height and stay aligned.
                        HStack(alignment: .top, spacing: Theme.Space.s) {
                            ForEach(group.rows[r].indices, id: \.self) { ToggleCard(card: group.rows[r][$0]) }
                            if group.rows[r].count < Theme.Grid.columns {
                                Color.clear.frame(maxWidth: .infinity)
                            }
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .padding(Theme.Space.m)
        .frame(width: Theme.Size.panelWidth)
        // Only the shape plus a rim inside it: no shadow, no halo outside.
        .background { panelBackground }
        .overlay { rim }
    }

    /// Thin light-catching edge, drawn inside the shape so it can never spill outside it.
    private var rim: some View {
        RoundedRectangle(cornerRadius: Theme.Radius.panel)
            .strokeBorder(
                LinearGradient(
                    stops: [
                        .init(color: Theme.Tone.rimBright, location: 0),
                        .init(color: Theme.Tone.rimFaint, location: Theme.Panel.rimFadeStart),
                        .init(color: Theme.Tone.rimFaint, location: Theme.Panel.rimFadeEnd),
                        .init(color: Theme.Tone.rimBright, location: 1),
                    ],
                    startPoint: .topLeading, endPoint: .bottomTrailing),
                lineWidth: Theme.Size.rimWidth)
            .allowsHitTesting(false)
    }

    @ViewBuilder private var panelBackground: some View {
        let shape = RoundedRectangle(cornerRadius: Theme.Radius.panel)
        if Theme.Panel.usesGlass && !isStaticRender {
            Color.clear.glassEffect(.regular, in: shape)
        } else {
            shape.fill(Theme.Tone.panelFill)
        }
    }

    /// Mark, name and chips on one line.
    private var header: some View {
        HStack(spacing: Theme.Space.s) {
            Image(nsImage: mark)
                .resizable()
                .frame(width: Theme.Size.headerMark, height: Theme.Size.headerMark)
                .foregroundStyle(Theme.Tone.primary)
            Text("comenu").font(Theme.Font.appName).foregroundStyle(Theme.Tone.primary)
            Spacer(minLength: 0)
            ForEach(facts, id: \.self) { Chip($0) }
        }
    }
}
