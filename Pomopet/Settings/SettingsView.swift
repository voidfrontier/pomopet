import KeyboardShortcuts
import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var focusLog: FocusLog
    @EnvironmentObject private var brain: PetBrain

    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginError: String?

    var body: some View {
        Form {
            Section("Timer") {
                Stepper(value: $settings.focusMinutes, in: 5...120, step: 5) {
                    Text("Durasi fokus: \(settings.focusMinutes) menit")
                }
                Stepper(value: $settings.breakMinutes, in: 1...30) {
                    Text("Durasi istirahat: \(settings.breakMinutes) menit")
                }
                Stepper(value: $settings.longBreakMinutes, in: 5...60, step: 5) {
                    Text("Istirahat panjang: \(settings.longBreakMinutes) menit")
                }
                Stepper(value: $settings.sessionsBeforeLongBreak, in: 2...8) {
                    Text("Istirahat panjang setiap \(settings.sessionsBeforeLongBreak) sesi")
                }
                Toggle("Tampilkan sisa waktu di bawah pet", isOn: $settings.showTimerUnderPet)
                Toggle("Tampilkan sisa waktu di menu bar", isOn: $settings.showTimerInMenuBar)
                Text("Perubahan berlaku untuk sesi berikutnya. Sesi di bawah 5 menit tidak dihitung.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Hari") {
                Picker("Hari berganti jam", selection: $settings.dayStartHour) {
                    ForEach(0..<24, id: \.self) { hour in
                        Text(String(format: "%02d:00", hour)).tag(hour)
                    }
                }
                Text("Task yang selesai disembunyikan dan hitungan \"tertunda\" bertambah pada jam ini.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Pet") {
                KeyboardShortcuts.Recorder("Tampilkan/sembunyikan pet:", name: .togglePet)
                LabeledContent("Tahap", value: brain.stage.displayName)
                LabeledContent("Total fokus", value: "\(focusLog.totalMinutes) menit")
                if let next = brain.stage.nextThreshold {
                    LabeledContent("Tahap berikutnya",
                                   value: "\(max(0, next - focusLog.totalMinutes)) menit lagi")
                }
                Text("Pet dan panel diset tidak ikut terekam saat screen share, tetapi di macOS 15+ banyak app (Zoom, Meet, screenshot bawaan) mengabaikannya. Sembunyikan pet dengan shortcut sebelum share layar.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            #if DEBUG
            Section("Debug: preview sprite") {
                Picker("Tahap", selection: $brain.previewStage) {
                    Text("Asli").tag(PetStage?.none)
                    ForEach(PetStage.allCases, id: \.self) { Text($0.displayName).tag(PetStage?.some($0)) }
                }
                Picker("Mood", selection: $brain.previewMood) {
                    Text("Asli").tag(PetMood?.none)
                    ForEach(PetMood.allCases, id: \.self) { Text($0.rawValue).tag(PetMood?.some($0)) }
                }
            }
            #endif

            Section("Umum") {
                Toggle("Jalankan saat login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, enabled in
                        setLaunchAtLogin(enabled)
                    }
                if let loginError {
                    Text(loginError)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        let service = SMAppService.mainApp
        let isEnabled = service.status == .enabled
        guard enabled != isEnabled else { return }
        do {
            if enabled {
                try service.register()
            } else {
                try service.unregister()
            }
            loginError = nil
        } catch {
            loginError = "Gagal: \(error.localizedDescription)"
            launchAtLogin = service.status == .enabled
        }
    }
}
