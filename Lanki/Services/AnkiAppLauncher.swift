import AppKit

/// Launches the Anki desktop app; AnkiConnect only answers while it is running.
enum AnkiAppLauncher {
    private static let bundleIdentifiers = ["net.ankiweb.dtop", "net.ankiweb.anki"]
    private static let appPaths = ["/Applications/Anki.app"]

    static func open() {
        let workspace = NSWorkspace.shared
        let configuration = NSWorkspace.OpenConfiguration()
        for identifier in bundleIdentifiers {
            if let url = workspace.urlForApplication(withBundleIdentifier: identifier) {
                workspace.openApplication(at: url, configuration: configuration)
                return
            }
        }
        for path in appPaths where FileManager.default.fileExists(atPath: path) {
            workspace.openApplication(at: URL(fileURLWithPath: path), configuration: configuration)
            return
        }
        workspace.launchApplication("Anki")
    }
}
