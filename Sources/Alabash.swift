import AppKit

@main
struct Alabash {
    @MainActor static func main() {
        let app = NSApplication.shared
        let delegate = GuardApp()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }
}
