import Foundation

/// Why a defaults command failed.
enum DefaultsProblem: Equatable, Sendable {
    /// TCC / sandbox refused access to the other app's container.
    case permission
    case other(String)

    static func classify(_ output: String) -> DefaultsProblem {
        let text = output.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = text.lowercased()
        if ["not permitted", "permission", "denied", "sandbox"].contains(where: lower.contains) { return .permission }
        return .other(text.components(separatedBy: .newlines).first ?? text)
    }
}

enum AutoHideReading: Equatable, Sendable {
    case on, off
    /// Could not tell. Never shown as a confident "off".
    case unreadable(DefaultsProblem)
}

/// Reads and changes "Automatically Show and Hide Menu Bar" (macOS 27).
/// The key lives in MenuBarAgent's container, so plain `defaults` can't reach it.
struct MenuBarAutoHideService: Sendable {
    static let container = "com.apple.MenuBar"
    static let domain = "com.apple.MenuBar"
    static let key = "MenuBarShowMenuItemsOnHover"
    /// Reads the live defaults key, so only MenuBarAgent has to be bounced.
    static let agentProcess = "MenuBarAgent"

    private static let defaults = "/usr/bin/defaults"
    private static let killall = "/usr/bin/killall"

    let runner: any CommandRunner
    let access: any ContainerAccess

    /// defaults' wording when the key or domain is absent, for read and for delete.
    /// "Could not find container" is a different failure and must not match.
    static func isMissing(_ output: String) -> Bool {
        let lower = output.lowercased()
        if lower.contains("could not find container") { return false }
        return lower.contains("does not exist") || lower.contains("could not find key")
            || (lower.contains("domain") && lower.contains("not found"))
    }

    /// A missing key or domain means off, whoever last touched it.
    func read() async -> AutoHideReading {
        guard access.hasAccess() else { return .unreadable(.permission) }
        let result = await runner.run(Self.defaults, ["-container", Self.container, "read", Self.domain, Self.key])
        if result.status == 0 {
            let value = result.output.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            return ["1", "true", "yes"].contains(value) ? .on : .off
        }
        if Self.isMissing(result.output) { return .off }
        return .unreadable(.classify(result.output))
    }

    /// nil means success.
    func enable() async -> DefaultsProblem? {
        guard access.hasAccess() else { return .permission }
        let result = await runner.run(Self.defaults, ["-container", Self.container, "write", Self.domain, Self.key, "-bool", "true"])
        return result.status == 0 ? nil : .classify(result.output)
    }

    /// Deletes the key instead of writing false: absent is the original state.
    func disable() async -> DefaultsProblem? {
        guard access.hasAccess() else { return .permission }
        let result = await runner.run(Self.defaults, ["-container", Self.container, "delete", Self.domain, Self.key])
        if result.status == 0 { return nil }
        // Deleting a key that is already gone is success: absent is what we want.
        // Don't re-read to decide: read and delete word "missing" differently.
        if Self.isMissing(result.output) { return nil }
        return .classify(result.output)
    }

    /// launchd (KeepAlive) respawns the agent right away.
    @discardableResult
    func restartAgent() async -> Bool {
        await runner.run(Self.killall, [Self.agentProcess]).status == 0
    }
}
