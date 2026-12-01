import AppKit
import Combine
import KeyboardShortcuts
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let settings: AppSettings
    let notifier: Notifier
    let sound: SoundPlayer
    let dayClock: DayClock
    let taskStore: TaskStore
    let focusLog: FocusLog
    let timer: TimerEngine
    let focusMode: FocusModeController
    let breakOverlay: BreakOverlayController
    let brain: PetBrain
    let agentHub: AgentHub
    let bubbles: BubbleCenter
    let chatter: ChatterEngine
    private var bubbleController: BubbleController?
    let petController: PetWindowController
    let taskPanel: TaskPanelController
    let settingsWindow: SettingsWindowController
    private var cancellables = Set<AnyCancellable>()

    override init() {
        let database = AppDatabase.openShared()
        settings = AppSettings()
        notifier = Notifier()
        sound = SoundPlayer(settings: settings)
        dayClock = DayClock(settings: settings)
        taskStore = TaskStore(database: database, dayClock: dayClock)
        focusLog = FocusLog(database: database, dayClock: dayClock)
        timer = TimerEngine(settings: settings, focusLog: focusLog, notifier: notifier, sound: sound, dayClock: dayClock)
        focusMode = FocusModeController(timer: timer, settings: settings)
        breakOverlay = BreakOverlayController(timer: timer, settings: settings)
        brain = PetBrain(timer: timer, store: taskStore, focusLog: focusLog, notifier: notifier, sound: sound)
        bubbles = BubbleCenter()
        agentHub = AgentHub(settings: settings, timer: timer, brain: brain, sound: sound,
                            notifier: notifier, bubbles: bubbles)
        chatter = ChatterEngine(settings: settings, timer: timer, brain: brain, store: taskStore,
                                focusLog: focusLog, bubbles: bubbles)
        petController = PetWindowController(brain: brain, timer: timer, settings: settings, agents: agentHub)

        let menu = PetMenuView()
            .environmentObject(taskStore)
            .environmentObject(timer)
            .environmentObject(focusLog)
            .environmentObject(settings)
            .environmentObject(focusMode)
            .environmentObject(agentHub)
        taskPanel = TaskPanelController(store: taskStore, content: AnyView(menu))

        let settingsView = SettingsView()
            .environmentObject(settings)
            .environmentObject(focusLog)
            .environmentObject(brain)
            .environmentObject(focusMode)
            .environmentObject(sound)
            .environmentObject(agentHub)
            .environmentObject(chatter)
        settingsWindow = SettingsWindowController(content: AnyView(settingsView))
        super.init()

        petController.onPetClick = { [weak self] petFrame in
            self?.taskPanel.toggle(nextTo: petFrame)
        }
        petController.onPetMovedOrHidden = { [weak self] in
            self?.taskPanel.close()
        }
        // Naga disembunyikan → gelembung ikut hilang.
        petController.$isVisible
            .filter { !$0 }
            .sink { [weak self] _ in self?.bubbles.dismiss() }
            .store(in: &cancellables)
        petController.canWander = { [weak self] in
            !(self?.taskPanel.isShown ?? false)
        }
        taskStore.taskCompleted
            .sink { [weak self] _ in self?.sound.play(.taskDone) }
            .store(in: &cancellables)
    }

    /// URL scheme `pomopet://` (integrasi agent). Didaftarkan sebelum launch selesai
    /// supaya URL yang membuka app juga tertangkap.
    func applicationWillFinishLaunching(_ notification: Notification) {
        NSAppleEventManager.shared().setEventHandler(
            self,
            andSelector: #selector(handleGetURL(_:withReplyEvent:)),
            forEventClass: AEEventClass(kInternetEventClass),
            andEventID: AEEventID(kAEGetURL)
        )
    }

    @objc private func handleGetURL(_ event: NSAppleEventDescriptor, withReplyEvent reply: NSAppleEventDescriptor) {
        guard let string = event.paramDescriptor(forKeyword: keyDirectObject)?.stringValue,
              let url = URL(string: string) else { return }
        agentHub.handle(url)
    }

    /// Cadangan kalau handler Apple Event di atas diganti oleh SwiftUI.
    func application(_ application: NSApplication, open urls: [URL]) {
        urls.forEach { agentHub.handle($0) }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        notifier.requestAuthorization()
        petController.show()
        bubbleController = BubbleController(center: bubbles, sound: sound) { [weak self] in
            self?.petController.petFrame
        }
        chatter.greet()

        KeyboardShortcuts.onKeyUp(for: .togglePet) { [weak self] in
            self?.petController.toggle()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        // Menit fokus yang sedang berjalan tetap dicatat saat app ditutup.
        timer.stop()
    }
}
