import KeyboardShortcuts
import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var focusLog: FocusLog
    @EnvironmentObject private var brain: PetBrain
    @EnvironmentObject private var focusMode: FocusModeController
    @EnvironmentObject private var sound: SoundPlayer
    @EnvironmentObject private var agents: AgentHub
    @EnvironmentObject private var chatter: ChatterEngine
    @State private var agentResult: String?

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
                Toggle("Tunggu konfirmasi sebelum istirahat", isOn: $settings.confirmBreak)
                Picker("Peringatan istirahat", selection: $settings.breakAlertStyle) {
                    ForEach(BreakAlertStyle.allCases) { Text($0.displayName).tag($0) }
                }
                Toggle("Tegur kalau tetap bekerja saat istirahat", isOn: $settings.nagDuringBreak)
                Toggle("Tampilkan sisa waktu di bawah pet", isOn: $settings.showTimerUnderPet)
                Toggle("Tampilkan sisa waktu di menu bar", isOn: $settings.showTimerInMenuBar)
                Text("Perubahan berlaku untuk sesi berikutnya. Sesi di bawah 5 menit tidak dihitung.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Interaksi pet") {
                Toggle("Jalan-jalan di pinggir layar saat santai", isOn: $settings.petWanders)
                Toggle("Jeda fokus otomatis saat tidak aktif", isOn: $settings.autoPauseWhenIdle)
                Stepper(value: $settings.idleMinutes, in: 1...15) {
                    Text("Tidak aktif selama: \(settings.idleMinutes) menit")
                }
                .disabled(!settings.autoPauseWhenIdle)
                Text("Menit saat kamu tidak aktif tidak dihitung sebagai fokus. Elus naga dengan menggerakkan kursor bolak-balik di atasnya; klik 3× cepat untuk kejutan.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Suara") {
                Toggle("Efek suara", isOn: $settings.soundEnabled)
                HStack {
                    Image(systemName: "speaker.fill").foregroundStyle(.secondary)
                    Slider(value: $settings.soundVolume, in: 0...1)
                    Image(systemName: "speaker.wave.3.fill").foregroundStyle(.secondary)
                }
                .disabled(!settings.soundEnabled)
                ForEach(SoundEvent.allCases) { event in
                    HStack {
                        Text(event.displayName)
                        Spacer()
                        Text(sound.sourceLabel(for: event))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Button {
                            sound.play(event, force: true)
                        } label: {
                            Image(systemName: "play.fill")
                        }
                        .buttonStyle(.borderless)
                        .help("Coba")
                        Button("Ganti…") { sound.chooseFile(for: event) }
                            .buttonStyle(.borderless)
                        if sound.customFiles[event] != nil {
                            Button {
                                sound.reset(event)
                            } label: {
                                Image(systemName: "arrow.uturn.backward")
                            }
                            .buttonStyle(.borderless)
                            .help("Kembali ke suara bawaan")
                        }
                    }
                }
                HStack {
                    Text("Suara panjang dipotong setelah 4 detik.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Buka folder suara kustom") { sound.openFolder() }
                        .buttonStyle(.borderless)
                        .font(.caption)
                }
            }
            .onAppear { sound.refresh() }

            Section("Obrolan naga") {
                TextField("Nama naga", text: $settings.petName)
                Picker("Seberapa sering ngobrol", selection: $settings.chatterFrequency) {
                    ForEach(ChatterFrequency.allCases) { Text($0.displayName).tag($0) }
                }
                Toggle("Suara ketik", isOn: $settings.chatterBlip)
                Text("Naga diam saat fokus. Saat santai ia bertanya hal random, memberi fun fact, atau melucu; saat istirahat sekali di awal. Klik gelembung untuk menutupnya.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                HStack {
                    Button("Ngobrol sekarang") { chatter.talkNow() }
                    Spacer()
                    Button("Lupakan jawabanku") { chatter.forgetAnswers() }
                        .foregroundStyle(.red)
                }
            }

            Section("Integrasi agent coding") {
                Toggle("Terima sinyal dari agent (pomopet://)", isOn: $settings.agentIntegration)
                Text("Claude Code, Antigravity, atau script lain bisa memberi tahu naga saat agent bekerja, menunggu input, selesai, atau error.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                HStack {
                    Button(agents.isCLIInstalled ? "Pasang ulang perintah pomopet-agent" : "Pasang perintah pomopet-agent") {
                        agentResult = agents.installCLI()
                    }
                    Button("Salin hooks Claude Code") {
                        agents.copyClaudeHooks()
                        agentResult = "✓ Disalin. Tempel bagian \"hooks\" ke ~/.claude/settings.json."
                    }
                }
                HStack {
                    Text("Tes:").foregroundStyle(.secondary)
                    Button("Bekerja") { test("working") }
                    Button("Menunggu") { test("waiting", message: "Butuh izin: npm install") }
                    Button("Selesai") { test("done", message: "Tests passed ✅") }
                    Button("Error") { test("error", message: "Build gagal") }
                }
                .buttonStyle(.borderless)
                if let agentResult {
                    Text(agentResult)
                        .font(.caption)
                        .foregroundStyle(agentResult.hasPrefix("✓") ? Color.green : Color.orange)
                        .textSelection(.enabled)
                }
                Link("Panduan integrasi (Claude Code & Antigravity)",
                     destination: URL(string: "https://github.com/voidfrontier/pomopet/blob/main/docs/AGENTS.md")!)
                    .font(.caption)
            }

            Section("Do Not Disturb") {
                Toggle("Aktifkan DND otomatis saat fokus", isOn: $settings.dndEnabled)
                Text("DND menyala saat fokus berjalan dan mati saat fokus selesai, di-stop, atau dijeda. Butuh dua shortcut di app Shortcuts (sekali saja).")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextField("Shortcut mulai", text: $settings.dndOnShortcut)
                TextField("Shortcut selesai", text: $settings.dndOffShortcut)
                HStack {
                    Button("Periksa") { focusMode.checkShortcuts() }
                    Button("Tes mulai") { focusMode.run(settings.dndOnShortcut) }
                    Button("Tes selesai") { focusMode.run(settings.dndOffShortcut) }
                    Spacer()
                    Button("Buka Shortcuts") { focusMode.openShortcutsApp() }
                }
                if let result = focusMode.lastResult {
                    Text(result)
                        .font(.caption)
                        .foregroundStyle(result.hasPrefix("✓") || result.hasSuffix("dijalankan.") ? Color.green : Color.orange)
                        .textSelection(.enabled)
                }
                DisclosureGroup("Cara membuat shortcut") {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("1. Buka app Shortcuts, buat shortcut baru bernama “\(settings.dndOnShortcut)”.")
                        Text("2. Tambahkan aksi **Set Focus** → **Do Not Disturb** → **Turn On** → **Until Turned Off**.")
                        Text("3. Buat shortcut kedua bernama “\(settings.dndOffShortcut)” dengan aksi **Set Focus** → **Do Not Disturb** → **Turn Off**.")
                        Text("4. Kembali ke sini, klik **Periksa**, lalu **Tes mulai** / **Tes selesai**.")
                    }
                    .font(.caption)
                    .padding(.top, 4)
                }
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
        .frame(width: 460, height: 640)
    }

    private func test(_ state: String, message: String = "") {
        var components = URLComponents()
        components.scheme = "pomopet"
        components.host = "agent"
        components.queryItems = [
            URLQueryItem(name: "state", value: state),
            URLQueryItem(name: "id", value: "tes"),
            URLQueryItem(name: "name", value: "Agent tes"),
            URLQueryItem(name: "message", value: message),
        ]
        if let url = components.url { agents.handle(url) }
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
