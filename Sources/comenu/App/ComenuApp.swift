import SwiftUI

@main
struct ComenuApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    // The status item and its panel live in AppDelegate; SwiftUI needs one scene.
    var body: some Scene {
        Settings { EmptyView() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var controller: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Add a feature = add a module here.
        controller = StatusItemController(modules: [
            MenuBarAutoHideModel(service: MenuBarAutoHideService(runner: ProcessRunner(), access: MenuBarContainerAccess())),
            LoginItemModel(),
        ])
    }
}
