import AppKit
import UserNotifications

/// Notifikasi lokal. Kalau izin notifikasi tidak ada (mis. masalah signing lokal),
/// cadangannya adalah suara sistem.
@MainActor
final class Notifier: NSObject, UNUserNotificationCenterDelegate {
    private var authorized = false

    func requestAuthorization() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        Task {
            do {
                authorized = try await center.requestAuthorization(options: [.alert, .sound])
            } catch {
                print("[Pomopet] izin notifikasi gagal: \(error)")
                authorized = false
            }
            print("[Pomopet] notifikasi diizinkan: \(authorized)")
        }
    }

    /// `silent`: tanpa suara notifikasi, karena efek suara Pomopet sudah diputar.
    func post(title: String, body: String, silent: Bool = false) {
        if !authorized && !silent {
            NSSound(named: "Glass")?.play()
        }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = silent ? nil : .default
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request) { error in
            if let error { print("[Pomopet] gagal kirim notifikasi: \(error)") }
        }
    }

    // Tampilkan banner walaupun app dianggap "aktif".
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async
        -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
