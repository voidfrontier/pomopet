import Foundation

/// Isi obrolan naga dari `Pomopet/Resources/chatter.json` (divalidasi `tools/check_chatter.py`).
struct ChatterContent: Decodable {
    struct Choice: Decodable {
        let id: String
        let label: String
        let reply: String
    }

    struct Question: Decodable {
        let id: String
        let text: String
        let choices: [Choice]
    }

    /// Tebak-tebakan: pertanyaan dulu, jawaban muncul setelah tombol diklik.
    struct Riddle: Decodable {
        let text: String
        let answer: String
    }

    struct Followup: Decodable {
        let text: String
        let requires: [String: String]
    }

    struct Context: Decodable {
        var lateNight: [String] = []
        var morning: [String] = []
        var manyMinutes: [String] = []
        var overdue: [String] = []
        var emptyToday: [String] = []
        var nearGrowth: [String] = []
        var streak: [String] = []
        var streakAtRisk: [String] = []
        var longSession: [String] = []
        var allDone: [String] = []
        var weekend: [String] = []
    }

    var greetings: [String] = []
    var facts: [String] = []
    var jokes: [String] = []
    var riddles: [Riddle] = []
    var walk: [String] = []
    var breakStart: [String] = []
    var questions: [Question] = []
    var followups: [Followup] = []
    var context = Context()

    static func load() -> ChatterContent {
        guard let url = Bundle.main.url(forResource: "chatter", withExtension: "json") else {
            print("[Pomopet] chatter.json tidak ditemukan")
            return ChatterContent()
        }
        do {
            return try JSONDecoder().decode(ChatterContent.self, from: Data(contentsOf: url))
        } catch {
            print("[Pomopet] chatter.json tidak valid: \(error)")
            return ChatterContent()
        }
    }
}
