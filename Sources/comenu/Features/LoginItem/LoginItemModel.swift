import ServiceManagement
import Observation

@MainActor
@Observable
final class LoginItemModel: FeatureModule {
    private(set) var status: SMAppService.Status
    private(set) var failed = false

    private let service: SMAppService

    init(service: SMAppService = .mainApp) {
        self.service = service
        self.status = service.status
    }

    /// Lives in the right-click menu only.
    var showsInPanel: Bool { false }

    var isOn: Bool { status == .enabled }
    var needsApproval: Bool { status == .requiresApproval }

    var card: CardDescription {
        var notes: [String] = []
        if needsApproval { notes.append(Copy.loginNeedsApproval) }
        if failed { notes.append(Copy.loginFailed) }
        return CardDescription(
            section: .startup, title: Copy.loginTitle, symbol: "power",
            state: needsApproval ? Copy.stateNeedsPermission : (isOn ? Copy.stateOn : Copy.stateOff),
            isOn: isOn, notes: notes,
            action: needsApproval ? .init(title: Copy.loginOpenSettings) { [self] in openSystemSettings() } : nil,
            onChange: { [self] in set($0) }
        )
    }

    func refresh() async { status = service.status }

    func set(_ wanted: Bool) {
        failed = false
        do {
            if wanted { try service.register() } else { try service.unregister() }
        } catch {
            failed = true
        }
        status = service.status
    }

    func openSystemSettings() { SMAppService.openSystemSettingsLoginItems() }
}
