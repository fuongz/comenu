import SwiftUI

extension EnvironmentValues {
    /// True only when the panel is rendered to an image (README screenshots).
    /// ImageRenderer can't draw glass or AppKit-backed controls, so the panel then
    /// uses the flat fill, a drawn switch picture and plain link text. The running app
    /// never sets this.
    @Entry var isStaticRender = false
}

/// A switch drawn in SwiftUI. The tile's switch is display-only anyway (the whole
/// tile is the button), so this only stands in for the native one in static renders.
struct SwitchPicture: View {
    let isOn: Bool

    var body: some View {
        Capsule()
            .fill(isOn ? Theme.Tone.on : Theme.Tone.switchOff)
            .frame(width: Theme.Size.switchWidth, height: Theme.Size.switchHeight)
            .overlay(alignment: isOn ? .trailing : .leading) {
                Circle()
                    .fill(Theme.Tone.knob)
                    .padding(Theme.Size.switchKnobInset)
            }
    }
}
