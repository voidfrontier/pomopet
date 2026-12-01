import AppKit
import Combine

/// Menyalakan/mematikan Do Not Disturb saat fokus.
///
/// macOS tidak punya API publik bagi app untuk mengubah Focus, jadi Pomopet
/// menjalankan dua shortcut buatan pengguna lewat `/usr/bin/shortcuts`:
/// satu untuk "Set Focus → Do Not Disturb → On", satu untuk "Off".
///
/// DND aktif hanya saat fokus berjalan (tidak dijeda) dan toggle di Pengaturan menyala.
/// Selesai, stop, jeda, atau toggle dimatikan → DND dimatikan.
@MainActor
final class FocusModeController: ObservableObject {
    @Published private(set) var dndActive = false
    @Published private(set) var lastResult: String?

    private let settings: AppSettings
    private var cancellables = Set<AnyCancellable>()

    init(timer: TimerEngine, settings: AppSettings) {
        self.settings = settings

        Publishers.CombineLatest3(timer.$phase, timer.$isPaused, settings.$dndEnabled)
            .map { phase, paused, enabled in enabled && phase == .focus && !paused }
            .removeDuplicates()
            .sink { [weak self] want in self?.apply(want) }
            .store(in: &cancellables)
    }

    private func apply(_ want: Bool) {
        guard want != dndActive else { return }
        dndActive = want
        run(want ? settings.dndOnShortcut : settings.dndOffShortcut)
    }

    // MARK: - Dipakai juga oleh tombol di Pengaturan

    func run(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            lastResult = "Nama shortcut kosong."
            return
        }
        Self.shortcuts(["run", trimmed]) { [weak self] status, output in
            self?.lastResult = status == 0
                ? "“\(trimmed)” dijalankan."
                : "Gagal menjalankan “\(trimmed)”. \(output)"
        }
    }

    /// Cek apakah kedua shortcut sudah dibuat.
    func checkShortcuts() {
        let wanted = [settings.dndOnShortcut, settings.dndOffShortcut]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        Self.shortcuts(["list"]) { [weak self] status, output in
            guard let self else { return }
            guard status == 0 else {
                self.lastResult = "Gagal membaca daftar shortcut. \(output)"
                return
            }
            let names = Set(output.split(separator: "\n").map {
                $0.trimmingCharacters(in: .whitespacesAndNewlines)
            })
            let missing = wanted.filter { !names.contains($0) }
            self.lastResult = missing.isEmpty
                ? "✓ Kedua shortcut ditemukan."
                : "Belum ada: " + missing.map { "“\($0)”" }.joined(separator: ", ")
        }
    }

    func openShortcutsApp() {
        if let url = URL(string: "shortcuts://") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: - Process

    private static func shortcuts(_ arguments: [String],
                                  completion: @escaping @MainActor (Int32, String) -> Void) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts")
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        process.terminationHandler = { finished in
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let text = String(decoding: data, as: UTF8.self)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let status = finished.terminationStatus
            Task { @MainActor in completion(status, text) }
        }
        do {
            try process.run()
        } catch {
            let message = error.localizedDescription
            Task { @MainActor in completion(-1, message) }
        }
    }
}
