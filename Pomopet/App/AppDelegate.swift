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
    let focusMode: FocusModeController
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
        focusMode = FocusModeController(timer: timer, settings: settings)
        brain = PetBrain(timer: timer, store: taskStore, focusLog: focusLog, notifier: notifier)
        petController = PetWindowController(brain: brain, timer: timer, settings: settings)

        let menu = PetMenuView()
            .environmentObject(taskStore)
            .environmentObject(timer)
            .environmentObject(focusLog)
            .environmentObject(settings)
            .environmentObject(focusMode)
        taskPanel = TaskPanelController(store: taskStore, content: AnyView(menu))

        let settingsView = SettingsView()
            .environmentObject(settings)
            .environmentObject(focusLog)
            .environmentObject(brain)
            .environmentObject(focusMode)
        settingsWindow = SettingsWindowController(content: AnyView(settingsView))
        super.init()

        petController.onPetClick = { [weak self] petFrame in
            self?.taskPanel.toggle(nextTo: petFrame)
        }
        petController.onPetMovedOrHidden = { [weak self] in
            self?.taskPanel.close()
        }
        petController.canWander = { [weak self] in
            !(self?.taskPanel.isShown ?? false)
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
