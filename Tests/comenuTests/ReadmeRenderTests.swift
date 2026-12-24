import Testing
import SwiftUI
import AppKit
@testable import comenu

private let readmeOutDir = ProcessInfo.processInfo.environment["COMENU_README_OUT"]

/// Renders the real PanelView to PNGs for the README. Skipped unless COMENU_README_OUT
/// is set (`mise run readme` sets it). All state comes from fakes: no real defaults
/// command, no real setting, no login item, no screen capture.
@MainActor @Suite struct ReadmeRenderTests {
    private enum Scene: String, CaseIterable { case on, off, permission }

    private static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    private func model(for scene: Scene) async -> MenuBarAutoHideModel {
        let runner = FakeRunner()
        // Fake defaults output: key present = on, missing = off.
        runner.readResult = scene == .on
            ? CommandResult(status: 0, output: "1\n")
            : CommandResult(status: 1, output: "Error: Could not find key 'MenuBarShowMenuItemsOnHover' in domain 'com.apple.MenuBar'.")
        let store = UserDefaults(suiteName: "comenu.readme.\(UUID())")!
        if scene == .on { store.set(true, forKey: "enabledByComenu") }   // "turned on by comenu": no extra note
        let model = MenuBarAutoHideModel(
            service: .init(runner: runner, access: FakeAccess(granted: scene != .permission)),
            probe: FakeProbe(hidden: true), store: store, settleDelay: .milliseconds(1))
        await model.refresh()
        return model
    }

    private func png(of view: some View) throws -> Data {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        _ = renderer.cgImage            // first pass warms up fonts and symbols
        let image = try #require(renderer.cgImage)
        let rep = NSBitmapImageRep(cgImage: image)
        return try #require(rep.representation(using: .png, properties: [:]))
    }

    @Test(.enabled(if: readmeOutDir != nil))
    func renderReadmeImages() async throws {
        let out = URL(fileURLWithPath: try #require(readmeOutDir), isDirectory: true)
        try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

        // The real glyph from Resources (the test bundle has no app resources).
        let glyph = MenuBarGlyph.template(NSImage(contentsOf: Self.root.appendingPathComponent("Resources/MenuBarGlyph.png")))
        let info = NSDictionary(contentsOf: Self.root.appendingPathComponent("Resources/Info.plist"))
        let facts = PanelView.facts(appVersion: info?["CFBundleShortVersionString"] as? String)

        for scene in Scene.allCases {
            let module = await model(for: scene)
            for (name, scheme) in [("light", ColorScheme.light), ("dark", .dark)] {
                let view = PanelView(modules: [module], mark: glyph, facts: facts)
                    .environment(\.isStaticRender, true)
                    .environment(\.colorScheme, scheme)
                try png(of: view).write(to: out.appendingPathComponent("panel-\(scene.rawValue)-\(name).png"))
            }
        }
    }
}
