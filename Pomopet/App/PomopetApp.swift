import SwiftUI

@main
struct PomopetApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuBarContent(pet: appDelegate.petController,
                           openSettings: { appDelegate.settingsWindow.show() })
        } label: {
            MenuBarLabel(timer: appDelegate.timer, settings: appDelegate.settings)
        }
    }
}

/// Ikon menu bar + countdown saat timer berjalan.
private struct MenuBarLabel: View {
    @ObservedObject var timer: TimerEngine
    @ObservedObject var settings: AppSettings

    var body: some View {
        if settings.showTimerInMenuBar && timer.phase != .idle {
            HStack(spacing: 3) {
                Image(systemName: icon)
                Text(timer.remainingString).monospacedDigit()
            }
        } else {
            Image(systemName: "pawprint.fill")
        }
    }

    private var icon: String {
        if timer.phase == .breakReady { return "bell.badge.fill" }
        if timer.isPaused { return "pause.fill" }
        return timer.phase == .focus ? "flame.fill" : "cup.and.saucer.fill"
    }
}

private struct MenuBarContent: View {
    @ObservedObject var pet: PetWindowController
    let openSettings: () -> Void

    var body: some View {
        Button(pet.isVisible ? "Sembunyikan Pet" : "Tampilkan Pet") { pet.toggle() }
        Button("Reset Posisi Pet") { pet.resetPosition() }
        Divider()
        Button("Pengaturan…") { openSettings() }
            .keyboardShortcut(",")
        Divider()
        Button("Keluar Pomopet") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}
