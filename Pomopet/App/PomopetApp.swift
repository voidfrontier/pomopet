import SwiftUI

@main
struct PomopetApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra("Pomopet", systemImage: "pawprint.fill") {
            MenuBarContent(pet: appDelegate.petController)
        }
    }
}

private struct MenuBarContent: View {
    @ObservedObject var pet: PetWindowController

    var body: some View {
        Button(pet.isVisible ? "Sembunyikan Pet" : "Tampilkan Pet") { pet.toggle() }
        Button("Reset Posisi Pet") { pet.resetPosition() }
        Divider()
        Button("Keluar Pomopet") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}
