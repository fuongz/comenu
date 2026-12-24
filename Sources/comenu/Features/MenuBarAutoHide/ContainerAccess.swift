import Foundation

/// Can this process see inside MenuBarAgent's container? Without Full Disk Access
/// macOS (TCC) does not fail loudly: `defaults read` pretends the domain is missing
/// and writes fail. So we ask first, and never trust "not found" without access.
protocol ContainerAccess: Sendable {
    func hasAccess() -> Bool
}

struct MenuBarContainerAccess: ContainerAccess {
    private let path = NSHomeDirectory() + "/Library/Containers/com.apple.MenuBarAgent/Data/Library/Preferences"

    func hasAccess() -> Bool {
        do {
            _ = try FileManager.default.contentsOfDirectory(atPath: path)
            return true
        } catch {
            let code = ((error as NSError).userInfo[NSUnderlyingErrorKey] as? NSError)?.code
            let denied = code == Int(EPERM) || code == Int(EACCES)
                || (error as NSError).code == NSFileReadNoPermissionError
            if denied { commandLog.error("no access to \(path, privacy: .public): \(error.localizedDescription, privacy: .public)") }
            // A missing folder is not a permission problem; defaults will say so itself.
            return !denied
        }
    }
}
