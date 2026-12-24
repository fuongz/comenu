# comenu

Menu bar app for macOS 26+ (Apple silicon) that controls system toggles.
Swift 6, SwiftUI, Swift Package Manager, no dependencies. Not sandboxed.

## Build and run

    mise run build        # builds, installs /Applications/comenu.app, opens it
    mise run test         # unit tests (fake command runner, never touches the system)

Needs [mise](https://mise.jdx.dev). On first use run `mise trust` once in this folder.

The script refuses to overwrite an `/Applications/comenu.app` that isn't comenu.

## Toggles

- **Tự ẩn/hiện menu bar**: macOS 27 "Automatically Show and Hide Menu Bar", via
  `defaults -container com.apple.MenuBar`. State is read from macOS each time the panel opens.
  If the change isn't applied live, comenu restarts `MenuBarAgent`.
- **Mở khi đăng nhập**: `SMAppService`, shows the real registration status. It lives in the
  menu you get by right-clicking the menu bar icon, next to **Thoát comenu**.

## Full Disk Access (required)

The auto-hide setting lives in MenuBarAgent's container
(`~/Library/Containers/com.apple.MenuBarAgent`), which macOS protects with TCC.
Without **Full Disk Access** a read looks like "key not found" and writes fail,
so comenu checks access first and, if missing, locks the toggle and shows a button
that opens System Settings > Privacy & Security > Full Disk Access. Add
`/Applications/comenu.app`, then return to the panel (reopen the app if it still says no).

The grant is tied to the app's signature. `mise run build` signs with the first
"Apple Development" identity in your keychain (or `COMENU_SIGN_IDENTITY=<hash or name>`),
which is stable across rebuilds, so the grant survives. With no such identity it falls
back to ad-hoc signing and warns; then the grant must be redone after every build.

Debug: Console.app, subsystem `com.fuongz.comenu` (every `defaults` command, exit code and output).
