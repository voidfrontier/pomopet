import AppKit
import KeyboardShortcuts
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let settings: AppSettings
    let notifier: Notifier
    let dayClock: DayClock
    let taskStore: TaskStore
    let focusLog: FocusLog
    let timer: TimerEngine
    let brain: PetBrain
    let petController: PetWindowController
    let taskPanel: TaskPanelController
    let settingsWindow: SettingsWindowController

    override init() {
        let database = AppDatabase.openShared()
        settings = AppSettings()
        notifier = Notifier()
        dayClock = DayClock(settings: settings)
        taskStore = TaskStore(database: database, dayClock: dayClock)
        focusLog = FocusLog(database: database, dayClock: dayClock)
        timer = TimerEngine(settings: settings, focusLog: focusLog, notifier: notifier, dayClock: dayClock)
        brain = PetBrain(timer: timer, store: taskStore, focusLog: focusLog, notifier: notifier)
        petController = PetWindowController(brain: brain, timer: timer, settings: settings)

        let menu = PetMenuView()
            .environmentObject(taskStore)
            .environmentObject(timer)
            .environmentObject(focusLog)
            .environmentObject(settings)
        taskPanel = TaskPanelController(store: taskStore, content: AnyView(menu))

        let settingsView = SettingsView()
            .environmentObject(settings)
            .environmentObject(focusLog)
            .environmentObject(brain)
        settingsWindow = SettingsWindowController(content: AnyView(settingsView))
        super.init()

        petController.onPetClick = { [weak self] petFrame in
            self?.taskPanel.toggle(nextTo: petFrame)
        }
        petController.onPetMovedOrHidden = { [weak self] in
            self?.taskPanel.close()
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        notifier.requestAuthorization()
        petController.show()

        KeyboardShortcuts.onKeyUp(for: .togglePet) { [weak self] in
            self?.petController.toggle()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        // Menit fokus yang sedang berjalan tetap dicatat saat app ditutup.
        timer.stop()
    }
}
