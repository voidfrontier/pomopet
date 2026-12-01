import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let taskStore: TaskStore
    let petController: PetWindowController
    let taskPanel: TaskPanelController

    override init() {
        taskStore = TaskStore(database: AppDatabase.openShared())
        petController = PetWindowController()
        taskPanel = TaskPanelController(store: taskStore)
        super.init()

        petController.onPetClick = { [weak self] petFrame in
            self?.taskPanel.toggle(nextTo: petFrame)
        }
        petController.onPetMovedOrHidden = { [weak self] in
            self?.taskPanel.close()
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        petController.show()
    }
}
