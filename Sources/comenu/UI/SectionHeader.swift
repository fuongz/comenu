import SwiftUI

/// A group of tiles under a small icon + title row. The whole row toggles the
/// group, and the choice is remembered across launches.
struct CollapsibleSection<Content: View>: View {
    let section: CardSection
    @ViewBuilder var content: () -> Content
    @AppStorage private var collapsed: Bool

    init(section: CardSection, @ViewBuilder content: @escaping () -> Content) {
        self.section = section
        self.content = content
        _collapsed = AppStorage(wrappedValue: false, "collapsed.\(section.title)")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            Button { collapsed.toggle() } label: {
                HStack(spacing: Theme.Space.s) {
                    Image(systemName: section.symbol).font(.system(size: Theme.Size.sectionIcon))
                    Text(section.title).font(Theme.Font.section)
                    Spacer(minLength: 0)
                    Image(systemName: collapsed ? "chevron.down" : "chevron.up").font(.system(size: Theme.Size.sectionIcon, weight: .semibold))
                }
                .foregroundStyle(Theme.Tone.secondary)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(section.title)
            .accessibilityValue(collapsed ? Copy.sectionCollapsed : Copy.sectionExpanded)
            .accessibilityAddTraits(.isHeader)
            if !collapsed { content() }
        }
    }
}
