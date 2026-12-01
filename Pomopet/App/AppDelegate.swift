import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let petController = PetWindowController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        petController.show()
    }
}
