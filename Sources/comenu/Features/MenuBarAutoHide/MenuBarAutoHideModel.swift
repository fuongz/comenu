import Foundation
import AppKit
import Observation

/// Where the current "on" came from; the card words it differently.
enum AutoHideOrigin: Equatable {
    case off
    case byComenu
    case elsewhere
}

@MainActor
@Observable
final class MenuBarAutoHideModel: FeatureModule {
    private(set) var isOn = false
    private(set) var isBusy = false
    private(set) var didRestartAgent = false
    private(set) var problem: DefaultsProblem?

    private let service: MenuBarAutoHideService
    private let probe: any MenuBarProbe
    private let store: UserDefaults
    private let settleDelay: Duration
    private let enabledByUsKey = "enabledByComenu"

    init(
        service: MenuBarAutoHideService,
        probe: any MenuBarProbe = ScreenMenuBarProbe(),
        store: UserDefaults = .standard,
        settleDelay: Duration = AppTiming.settle
    ) {
        self.service = service
        self.probe = probe
        self.store = store
        self.settleDelay = settleDelay
    }

    var origin: AutoHideOrigin {
        guard isOn else { return .off }
        return store.bool(forKey: enabledByUsKey) ? .byComenu : .elsewhere
    }

    /// Lives in the panel only.
    var showsInMenu: Bool { false }

    var card: CardDescription {
        var notes: [String] = []
        // Only the surprising case is worth a note; our own on/off and restarts stay quiet.
        if origin == .elsewhere { notes.append(Copy.turnedOnElsewhere) }
        var action: CardDescription.Action?
        switch problem {
        case .permission:
            notes.append(Copy.permissionGuide)
            action = .init(title: Copy.openFullDiskAccess) { NSWorkspace.shared.open(Links.fullDiskAccess) }
        case .other(let message):
            notes.append(message.isEmpty ? Copy.writeFailed : "\(Copy.writeFailed) \(message)")
        case nil: break
        }
        return CardDescription(
            section: .interface, title: Copy.autoHideTitle, subtitle: Copy.autoHideSubtitle, symbol: "menubar.rectangle",
            state: problem == .permission ? Copy.stateNeedsPermission : (isOn ? Copy.stateOn : Copy.stateOff),
            isOn: isOn, isBusy: isBusy || problem == .permission,
            lockedReason: problem == .permission ? Copy.needsFullDiskAccess : nil,
            notes: notes, action: action,
            onChange: { [self] wanted in Task { await set(wanted) } }
        )
    }

    /// Source of truth is macOS, never our own memory of what we did.
    func refresh() async {
        switch await service.read() {
        case .on:
            isOn = true
            problem = nil
        case .off:
            isOn = false
            problem = nil
            store.removeObject(forKey: enabledByUsKey)
        case .unreadable(let why):
            // Keep what we last knew, but say we can't verify it.
            problem = why
        }
    }

    func set(_ wanted: Bool) async {
        guard !isBusy else { return }
        isBusy = true
        problem = nil
        didRestartAgent = false
        defer { isBusy = false }

        if let why = wanted ? await service.enable() : await service.disable() {
            await refresh()
            problem = why
            return
        }
        if wanted { store.set(true, forKey: enabledByUsKey) } else { store.removeObject(forKey: enabledByUsKey) }

        if !(await appliedLive(wanted)) {
            didRestartAgent = await service.restartAgent()
            commandLog.notice("write not live; restarted MenuBarAgent: \(self.didRestartAgent, privacy: .public)")
        }
        await refresh()
    }

    private func appliedLive(_ wanted: Bool) async -> Bool {
        for _ in 0..<AppTiming.settleChecks {
            try? await Task.sleep(for: settleDelay)
            if probe.isMenuBarHidden() == wanted { return true }
        }
        return false
    }
}
