import SwiftUI

/// The one view that draws any feature's tile. The whole top area is one button, so
/// a click anywhere on it toggles exactly once (the switch is only a picture of the
/// state). Notes and the action button sit outside it and keep their own behaviour.
struct ToggleCard: View {
    let card: CardDescription
    @Environment(\.isStaticRender) private var isStaticRender

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button { card.onChange(!card.isOn) } label: { face }
                .buttonStyle(TileButtonStyle())
                .disabled(card.isBusy)
                // One element for VoiceOver and keyboard: label, state, toggle trait.
                .accessibilityLabel(card.title)
                .accessibilityValue(card.state)
                .accessibilityAddTraits(.isToggle)
            if hasFooter {
                VStack(alignment: .leading, spacing: Theme.Space.xs) {
                    if let detail = card.detail { NoteText(detail) }
                    ForEach(card.notes, id: \.self) { NoteText($0) }
                    if let action = card.action {
                        if isStaticRender {
                            Text(action.title).font(Theme.Font.caption).foregroundStyle(Color.accentColor)
                        } else {
                            Button(action.title) { action.run() }
                                .buttonStyle(.link)
                                .font(Theme.Font.caption)
                        }
                    }
                }
                .padding(.horizontal, Theme.Space.m)
                .padding(.bottom, Theme.Space.m)
            }
        }
        .frame(maxWidth: .infinity, minHeight: Theme.Size.tileHeight, maxHeight: .infinity, alignment: .topLeading)
        .background(Theme.Tone.tileFill, in: RoundedRectangle(cornerRadius: Theme.Radius.card))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card).strokeBorder(Theme.Tone.tileBorder, lineWidth: Theme.Size.borderWidth))
    }

    private var hasFooter: Bool { card.detail != nil || !card.notes.isEmpty || card.action != nil }

    private var face: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            HStack(alignment: .top) {
                Image(systemName: card.symbol)
                    .font(.system(size: Theme.Size.tileIcon, weight: .medium))
                    .foregroundStyle(card.isOn ? Theme.Tone.primary : Theme.Tone.secondary)
                Spacer(minLength: 0)
                Group {
                    if isStaticRender {
                        SwitchPicture(isOn: card.isOn)
                    } else {
                        Toggle(card.title, isOn: .constant(card.isOn))
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .controlSize(.small)
                            .tint(Theme.Tone.on)
                    }
                }
                // Display only: the surrounding button owns the click.
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            Spacer(minLength: Theme.Space.s)
            Text(card.title).font(Theme.Font.title).foregroundStyle(Theme.Tone.primary)
            if let subtitle = card.subtitle {
                Text(subtitle).font(Theme.Font.subtitle).foregroundStyle(Theme.Tone.secondary).lineLimit(1)
            }
        }
        .padding(Theme.Space.m)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        // Only the control dims when locked; the notes explaining why stay readable.
        .opacity(card.isBusy ? Theme.Tone.lockedOpacity : 1)
        .contentShape(Rectangle())
    }
}

/// Quiet feedback inside the tile: a faint wash on hover, a stronger one while pressed.
private struct TileButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        TileFace(configuration: configuration)
    }

    private struct TileFace: View {
        let configuration: Configuration
        @Environment(\.isEnabled) private var isEnabled
        @State private var hovering = false

        var body: some View {
            configuration.label
                .background(wash)
                .onHover { hovering = $0 }
        }

        private var wash: Color {
            guard isEnabled else { return .clear }
            if configuration.isPressed { return Theme.Tone.pressedWash }
            return hovering ? Theme.Tone.hoverWash : .clear
        }
    }
}

struct Chip: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .font(Theme.Font.chip)
            .foregroundStyle(Theme.Tone.primary)
            .padding(.horizontal, Theme.Space.s)
            .padding(.vertical, Theme.Space.hair)
            .background(Theme.Tone.chipFill, in: RoundedRectangle(cornerRadius: Theme.Radius.chip))
    }
}

struct NoteText: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .font(Theme.Font.caption)
            .foregroundStyle(Theme.Tone.secondary)
            .lineLimit(Theme.Size.noteLines)
            .fixedSize(horizontal: false, vertical: true)
    }
}
