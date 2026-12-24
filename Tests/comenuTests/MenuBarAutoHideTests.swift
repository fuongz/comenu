import Testing
import Foundation
@testable import comenu

/// Records calls and replays canned results; never runs a real command.
final class FakeRunner: CommandRunner, @unchecked Sendable {
    private let lock = NSLock()
    private var _calls: [[String]] = []
    var readResult = CommandResult(status: 1, output: "Domain not found")
    var deleteResult = CommandResult(status: 0, output: "")
    var calls: [[String]] { lock.withLock { _calls } }

    func run(_ executable: String, _ arguments: [String]) async -> CommandResult {
        lock.withLock { _calls.append([executable] + arguments) }
        if arguments.contains("read") { return readResult }
        if arguments.contains("delete") { return deleteResult }
        return CommandResult(status: 0, output: "")
    }
}

struct FakeAccess: ContainerAccess {
    var granted = true
    func hasAccess() -> Bool { granted }
}

struct FakeProbe: MenuBarProbe {
    var hidden: Bool
    @MainActor func isMenuBarHidden() -> Bool { hidden }
}

@Suite struct MenuBarAutoHideTests {
    @Test func missingKeyMeansOff() async {
        let runner = FakeRunner()
        #expect(await MenuBarAutoHideService(runner: runner, access: FakeAccess()).read() == .off)
    }

    @Test func readsOne() async {
        let runner = FakeRunner()
        runner.readResult = CommandResult(status: 0, output: "1\n")
        #expect(await MenuBarAutoHideService(runner: runner, access: FakeAccess()).read() == .on)
    }

    @Test func enableWritesTrueAndDisableDeletes() async {
        let runner = FakeRunner()
        let service = MenuBarAutoHideService(runner: runner, access: FakeAccess())
        await service.enable()
        await service.disable()
        let args = runner.calls.map { $0.dropFirst().joined(separator: " ") }
        #expect(args[0] == "-container com.apple.MenuBar write com.apple.MenuBar MenuBarShowMenuItemsOnHover -bool true")
        #expect(args[1] == "-container com.apple.MenuBar delete com.apple.MenuBar MenuBarShowMenuItemsOnHover")
        #expect(!args.contains { $0.contains("-bool false") })
    }

    @MainActor @Test func restartsAgentWhenNotLive() async {
        let runner = FakeRunner()
        let suite = UserDefaults(suiteName: "comenu.test.\(UUID())")!
        let model = MenuBarAutoHideModel(service: .init(runner: runner, access: FakeAccess()), probe: FakeProbe(hidden: false), store: suite, settleDelay: .milliseconds(1))
        await model.set(true)
        #expect(runner.calls.contains { $0.last == "MenuBarAgent" })
        #expect(model.didRestartAgent)
    }

    @MainActor @Test func noRestartWhenLive() async {
        let runner = FakeRunner()
        let suite = UserDefaults(suiteName: "comenu.test.\(UUID())")!
        let model = MenuBarAutoHideModel(service: .init(runner: runner, access: FakeAccess()), probe: FakeProbe(hidden: true), store: suite, settleDelay: .milliseconds(1))
        await model.set(true)
        #expect(!runner.calls.contains { $0.last == "MenuBarAgent" })
    }

    @MainActor @Test func onWithoutOurFlagIsElsewhere() async {
        let runner = FakeRunner()
        runner.readResult = CommandResult(status: 0, output: "1\n")
        let suite = UserDefaults(suiteName: "comenu.test.\(UUID())")!
        let model = MenuBarAutoHideModel(service: .init(runner: runner, access: FakeAccess()), probe: FakeProbe(hidden: true), store: suite, settleDelay: .milliseconds(1))
        await model.refresh()
        #expect(model.origin == .elsewhere)
    }

    @Test func permissionErrorIsNotOff() async {
        let runner = FakeRunner()
        runner.readResult = CommandResult(status: 1, output: "Operation not permitted")
        #expect(await MenuBarAutoHideService(runner: runner, access: FakeAccess()).read() == .unreadable(.permission))
    }

    @MainActor @Test func unreadableKeepsStateAndShowsGuidance() async {
        let runner = FakeRunner()
        runner.readResult = CommandResult(status: 1, output: "Operation not permitted")
        let suite = UserDefaults(suiteName: "comenu.test.\(UUID())")!
        let model = MenuBarAutoHideModel(service: .init(runner: runner, access: FakeAccess()), probe: FakeProbe(hidden: true), store: suite, settleDelay: .milliseconds(1))
        await model.refresh()
        #expect(model.problem == .permission)
        #expect(model.card.action != nil)
    }

    @Test func noAccessNeverReadsOffAndNeverRunsDefaults() async {
        let runner = FakeRunner()
        let service = MenuBarAutoHideService(runner: runner, access: FakeAccess(granted: false))
        #expect(await service.read() == .unreadable(.permission))
        #expect(await service.enable() == .permission)
        #expect(await service.disable() == .permission)
        #expect(runner.calls.isEmpty)
    }

    @MainActor @Test func noAccessLocksToggleWithGuidance() async {
        let suite = UserDefaults(suiteName: "comenu.test.\(UUID())")!
        let model = MenuBarAutoHideModel(service: .init(runner: FakeRunner(), access: FakeAccess(granted: false)), probe: FakeProbe(hidden: true), store: suite, settleDelay: .milliseconds(1))
        await model.refresh()
        #expect(model.card.isBusy)
        #expect(model.card.notes.contains(Copy.permissionGuide))
        #expect(model.card.action?.title == Copy.openFullDiskAccess)
    }

    private static let missingKey = CommandResult(status: 1, output: "Error: Could not find key 'MenuBarShowMenuItemsOnHover' in domain 'com.apple.MenuBar'.")

    @Test func deletingMissingKeyIsSuccess() async {
        let runner = FakeRunner()
        runner.deleteResult = Self.missingKey
        runner.readResult = Self.missingKey   // read words it the same way in a container
        let service = MenuBarAutoHideService(runner: runner, access: FakeAccess())
        #expect(await service.disable() == nil)
        #expect(await service.read() == .off)
    }

    @Test func missingContainerIsNotMissingKey() async {
        let runner = FakeRunner()
        runner.deleteResult = CommandResult(status: 1, output: "Could not find container with identifier 'x'")
        let service = MenuBarAutoHideService(runner: runner, access: FakeAccess())
        #expect(await service.disable() != nil)
    }

    @MainActor @Test func turningOffWithKeyAbsentShowsNoError() async {
        let runner = FakeRunner()
        runner.deleteResult = Self.missingKey
        runner.readResult = Self.missingKey
        let suite = UserDefaults(suiteName: "comenu.test.\(UUID())")!
        let model = MenuBarAutoHideModel(service: .init(runner: runner, access: FakeAccess()), probe: FakeProbe(hidden: false), store: suite, settleDelay: .milliseconds(1))
        await model.set(false)
        #expect(model.problem == nil)
        #expect(!model.card.notes.contains { $0.contains(Copy.writeFailed) })
    }
}
