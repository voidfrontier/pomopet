import AppKit

/// Posisi pet disimpan relatif terhadap layar tempatnya berada,
/// supaya tetap benar walau susunan monitor berubah.
struct SavedPetPosition: Codable {
    var displayUUID: String
    var offsetX: Double
    var offsetY: Double
}

enum PetPositionStore {
    private static let key = "pet.position.v1"

    static func load() -> SavedPetPosition? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(SavedPetPosition.self, from: data)
    }

    static func save(_ position: SavedPetPosition) {
        guard let data = try? JSONEncoder().encode(position) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}

extension NSScreen {
    /// UUID layar yang stabil antar reboot (berbeda dengan CGDirectDisplayID).
    var displayUUID: String? {
        guard let number = deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber,
              let uuid = CGDisplayCreateUUIDFromDisplayID(number.uint32Value)?.takeRetainedValue()
        else { return nil }
        return CFUUIDCreateString(nil, uuid) as String
    }
}
