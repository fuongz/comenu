<p align="center">
  <img src="assets/readme/logo.png" alt="comenu logo: a rounded letter c cradling a toggle knob" width="112">
</p>

<h1 align="center">comenu</h1>

<p align="center">A quiet macOS menu bar app that flips system toggles for you, with the real state always on show.</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/readme/panel-on-dark.png">
    <img src="assets/readme/panel-on-light.png" alt="The comenu panel with the auto-hide menu bar toggle switched on" width="340">
  </picture>
</p>

> The UI text is in Vietnamese. The code, tasks and docs are in English.

## Features

- **Auto-hide menu bar** (macOS 27, "Automatically Show and Hide Menu Bar"). One tile, one click anywhere on it.
  The state is read from macOS every time the panel opens, so it is right even if you changed the setting somewhere else
  (the tile then says it was turned on elsewhere). If a change doesn't apply live, comenu restarts `MenuBarAgent` for you.
- **Open at login**, in the menu you get by right-clicking the menu bar icon. It shows the real `SMAppService` status,
  tells you when approval is needed and can open Login Items settings.
- **Honest about permissions.** Without Full Disk Access macOS makes the setting look like it doesn't exist.
  comenu checks access first and, if it is missing, says so and locks the tile instead of showing a false "off".
- **Native and quiet.** One menu bar icon, one panel, light and dark, system font and SF Symbols, no dependencies.

### States

<table>
  <tr>
    <td align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="assets/readme/panel-off-dark.png">
        <img src="assets/readme/panel-off-light.png" alt="The auto-hide toggle switched off" width="320">
      </picture>
      <br><sub>Off</sub>
    </td>
    <td align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="assets/readme/panel-permission-dark.png">
        <img src="assets/readme/panel-permission-light.png" alt="The tile locked, asking for Full Disk Access" width="320">
      </picture>
      <br><sub>Needs Full Disk Access</sub>
    </td>
  </tr>
</table>

These images are rendered from the real `PanelView` with fake state by `mise run readme`
(see [Notes](#notes) for how they differ from the live panel).

## Install

You need macOS 26 or later on Apple silicon, Xcode with Swift 6, and [mise](https://mise.jdx.dev).

```sh
git clone https://github.com/fuongz/comenu.git
cd comenu
mise trust        # once: lets mise read this folder's mise.toml
mise run build    # builds, installs /Applications/comenu.app and opens it
```

Then grant **Full Disk Access** (the auto-hide setting needs it, see below):

1. Click the comenu icon in the menu bar. The tile shows a **Mở Full Disk Access** button (the UI text is Vietnamese).
2. In System Settings > Privacy & Security > Full Disk Access, add `/Applications/comenu.app` and switch it on.
3. Return to the panel. Reopen the app if it still says access is missing.

`mise run build` refuses to overwrite an `/Applications/comenu.app` that isn't comenu.

## Development

| Task | What it does |
| --- | --- |
| `mise run build` | Release build, sign, install into `/Applications`, open |
| `mise run test` | Unit tests, with a fake command runner that never touches the system |
| `mise run icon` | Regenerate the app icon and menu bar glyph from `Tools/make-logo.swift` |
| `mise run readme` | Re-render the README images in `assets/readme/` |

Each feature is a module that describes its cards as data (`CardDescription`); one generic view draws them.
Adding a toggle means adding a module and listing it in `ComenuApp.swift`.

## Notes

### Full Disk Access (required)

The auto-hide setting lives in MenuBarAgent's container
(`~/Library/Containers/com.apple.MenuBarAgent`), which macOS protects with TCC.
Without **Full Disk Access** a read looks like "key not found" and writes fail,
so comenu checks access first and, if missing, locks the toggle and shows a button
that opens System Settings > Privacy & Security > Full Disk Access.

The grant is tied to the app's signature. `mise run build` signs with the first
"Apple Development" identity in your keychain (or `COMENU_SIGN_IDENTITY=<hash or name>`),
which is stable across rebuilds, so the grant survives. With no such identity it falls
back to ad-hoc signing and warns; then the grant must be redone after every build.

### How the setting is changed

- On: `defaults -container com.apple.MenuBar write com.apple.MenuBar MenuBarShowMenuItemsOnHover -bool true`
- Off: the same with `delete` (comenu never writes `false`; a missing key means off).
- The key is observed by `MenuBarAgent`. If the menu bar doesn't follow after a write, comenu runs
  `killall MenuBarAgent` and launchd brings it straight back.

### The README images

`mise run readme` renders `PanelView` with SwiftUI's `ImageRenderer`, using fake models only: no screen capture,
no real setting, no login item. `ImageRenderer` can't draw Liquid Glass or AppKit-backed controls, so the render uses
a flat panel fill, a drawn switch and plain link text. The live panel uses a glass background, the native switch and a
real link button, so its translucent background picks up what is behind it.

### Debugging

Console.app, subsystem `com.fuongz.comenu`: every `defaults` command with its exit code and output.

## Credits

The idea of describing each feature as data and drawing it with one view, and the section and tile layout, are inspired by
[traf/console](https://github.com/traf/console) (MIT). comenu is written from scratch and shares none of its code, images or assets.
