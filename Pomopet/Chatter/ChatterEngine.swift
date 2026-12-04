import Combine
import Foundation

/// Naga mengajak ngobrol: pertanyaan random (dengan pilihan jawaban), fun fact, lelucon, tebak-tebakan,
/// komentar saat jalan-jalan / awal istirahat, dan komentar sesuai keadaan (jam, task, menit fokus).
///
/// Aturan:
/// - Diam total saat fokus dan saat menunggu konfirmasi istirahat.
/// - Obrolan acak sesuai `ChatterFrequency` (default 8–20 menit), hanya saat santai.
/// - Satu kalimat di awal istirahat; kadang berkomentar saat jalan-jalan.
/// - Jawaban pertanyaan diingat (UserDefaults) dan kadang dipakai lagi (followups).
@MainActor
final class ChatterEngine: ObservableObject {
    private let content = ChatterContent.load()
    private let settings: AppSettings
    private let timer: TimerEngine
    private let brain: PetBrain
    private let store: TaskStore
    private let focusLog: FocusLog
    private let bubbles: BubbleCenter

    private var nextTalk = Date()
    private var recent: [String] = []
    private var lastMorningDay: Date?
    private var lastWeekendDay: Date?
    /// Sesi panjang yang sudah dikomentari (supaya tidak diulang).
    private var commentedSessionAt: Date?
    private var cancellables = Set<AnyCancellable>()

    private static let answersKey = "chatter.answers"
    private static let recentLimit = 40
    private static let maxLength = 100
    /// Sesi fokus sepanjang ini (menit) dapat komentar khusus.
    private static let longSessionMinutes = 45

    init(settings: AppSettings, timer: TimerEngine, brain: PetBrain, store: TaskStore,
         focusLog: FocusLog, bubbles: BubbleCenter) {
        self.settings = settings
        self.timer = timer
        self.brain = brain
        self.store = store
        self.focusLog = focusLog
        self.bubbles = bubbles
        scheduleNext()

        Timer.publish(every: 15, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] now in self?.tick(now) }
            .store(in: &cancellables)

        // Awal istirahat: satu kalimat (setelah suara "box box").
        timer.$phase
            .removeDuplicates()
            .dropFirst()
            .filter { $0 == .breakTime }
            .sink { [weak self] _ in
                Task { [weak self] in
                    try? await Task.sleep(for: .seconds(3))
                    self?.sayBreakLine()
                }
            }
            .store(in: &cancellables)

        // Jalan-jalan: kadang berkomentar.
        brain.$mood
            .removeDuplicates()
            .filter { $0 == .walk }
            .sink { [weak self] _ in
                guard let self, Double.random(in: 0...1) < 0.6 else { return }
                self.say(self.pick(self.content.walk))
            }
            .store(in: &cancellables)

        settings.$chatterFrequency
            .dropFirst()
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in self?.scheduleNext() }
            }
            .store(in: &cancellables)
    }

    // MARK: - Publik

    /// Sapaan saat app dibuka.
    func greet() {
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(4))
            guard let self, self.canTalk else { return }
            self.say(self.pick(self.content.greetings))
        }
    }

    /// Tombol "Ngobrol sekarang" di Pengaturan.
    func talkNow() {
        talkRandom(force: true)
        scheduleNext()
    }

    func forgetAnswers() {
        UserDefaults.standard.removeObject(forKey: Self.answersKey)
    }

    var answerCount: Int { answers.count }

    // MARK: - Jadwal

    private var canTalk: Bool {
        settings.chatterFrequency != .off
            && timer.phase != .focus
            && timer.phase != .breakReady
            && !bubbles.isShowing
    }

    private func scheduleNext() {
        guard let range = settings.chatterFrequency.minutes else {
            nextTalk = .distantFuture
            return
        }
        nextTalk = Date().addingTimeInterval(Double.random(in: range) * 60)
    }

    private func tick(_ now: Date) {
        guard now >= nextTalk else { return }
        // Saat istirahat cukup kalimat pembuka; obrolan acak hanya saat santai.
        if canTalk && timer.phase == .idle {
            talkRandom(force: false)
        }
        scheduleNext()
    }

    private func sayBreakLine() {
        guard settings.chatterFrequency != .off, timer.phase == .breakTime, !bubbles.isShowing else { return }
        if let line = longSessionLine(within: 5 * 60), Double.random(in: 0...1) < 0.7 {
            say(line)
            return
        }
        let pool = content.breakStart + content.jokes + content.facts
        say(pick(pool))
    }

    // MARK: - Pilih obrolan

    private func talkRandom(force: Bool) {
        guard force || canTalk else { return }
        if force { bubbles.dismiss() }

        let contextLine = contextualLine()
        let followup = followupLine()
        var options: [(weight: Double, run: () -> Void)] = [
            (30, { [unowned self] in ask() }),
            (25, { [unowned self] in say(pick(content.facts)) }),
            (25, { [unowned self] in say(pick(content.jokes)) }),
        ]
        if !content.riddles.isEmpty { options.append((20, { [unowned self] in riddle() })) }
        if let contextLine { options.append((25, { [unowned self] in say(contextLine) })) }
        if let followup { options.append((10, { [unowned self] in say(followup) })) }

        let total = options.reduce(0) { $0 + $1.weight }
        var roll = Double.random(in: 0..<total)
        for option in options {
            if roll < option.weight {
                option.run()
                return
            }
            roll -= option.weight
        }
        options.last?.run()
    }

    private func ask() {
        let fresh = content.questions.filter { !recent.contains($0.id) }
        guard let question = (fresh.isEmpty ? content.questions : fresh).randomElement() else { return }
        remember(question.id)
        let choices = question.choices.map { BubbleChoice(id: $0.id, label: $0.label) }
        let replies = Dictionary(uniqueKeysWithValues: question.choices.map { ($0.id, $0.reply) })
        let text = fill(question.text)
        bubbles.show(BubbleContent(text: text, choices: choices, onChoose: { [weak self] choice in
            guard let self else { return }
            self.saveAnswer(question.id, choice.id)
            self.brain.react(.happy, for: 1.5)
            if let reply = replies[choice.id] {
                Task { [weak self] in
                    try? await Task.sleep(for: .milliseconds(400))
                    self?.say(reply)
                }
            }
        }))
    }

    private func riddle() {
        let fresh = content.riddles.filter { !recent.contains($0.text) }
        guard let riddle = (fresh.isEmpty ? content.riddles : fresh).randomElement() else { return }
        remember(riddle.text)
        let choices = [BubbleChoice(id: "jawab", label: "🤔 Apa ya?"), BubbleChoice(id: "nyerah", label: "🏳️ Nyerah")]
        bubbles.show(BubbleContent(text: fill("Tebak-tebakan: " + riddle.text), choices: choices,
                                   onChoose: { [weak self] _ in
            Task { [weak self] in
                try? await Task.sleep(for: .milliseconds(400))
                self?.brain.react(.happy, for: 1.5)
                self?.say(riddle.answer)
            }
        }))
    }

    private func say(_ text: String?) {
        guard let text, !text.isEmpty else { return }
        bubbles.show(BubbleContent(text: String(fill(text).prefix(Self.maxLength))))
    }

    /// Pilih acak, hindari yang baru saja dipakai.
    private func pick(_ pool: [String]) -> String? {
        let fresh = pool.filter { !recent.contains($0) }
        guard let line = (fresh.isEmpty ? pool : fresh).randomElement() else { return nil }
        remember(line)
        return line
    }

    private func remember(_ key: String) {
        recent.append(key)
        if recent.count > Self.recentLimit { recent.removeFirst(recent.count - Self.recentLimit) }
    }

    // MARK: - Konteks

    private func contextualLine() -> String? {
        let now = Date()
        let hour = Calendar.current.component(.hour, from: now)
        var candidates: [String?] = []

        if hour >= 23 || hour < 4 {
            candidates.append(pick(content.context.lateNight))
        }
        if (5..<11).contains(hour), lastMorningDay.map({ !Calendar.current.isDate($0, inSameDayAs: now) }) ?? true {
            lastMorningDay = now
            candidates.append(pick(content.context.morning))
        }
        if focusLog.todayMinutes >= 100 {
            candidates.append(pick(content.context.manyMinutes))
        }
        if store.maxOverdueDays >= 3 {
            candidates.append(pick(content.context.overdue))
        }
        if store.today.isEmpty {
            candidates.append(pick(content.context.emptyToday))
        } else if store.openCount(in: .today) == 0 {
            candidates.append(pick(content.context.allDone))
        }
        if focusLog.streakDays >= 3, focusLog.hasFocusToday {
            candidates.append(pick(content.context.streak))
        }
        if focusLog.streakDays >= 2, !focusLog.hasFocusToday, (16..<23).contains(hour) {
            candidates.append(pick(content.context.streakAtRisk))
        }
        if let line = longSessionLine(within: 30 * 60) {
            candidates.append(line)
        }
        if Calendar.current.isDateInWeekend(now),
           lastWeekendDay.map({ !Calendar.current.isDate($0, inSameDayAs: now) }) ?? true {
            lastWeekendDay = now
            candidates.append(pick(content.context.weekend))
        }
        if let next = brain.stage.nextThreshold, (1...30).contains(next - focusLog.totalMinutes) {
            candidates.append(pick(content.context.nearGrowth))
        }
        return candidates.compactMap { $0 }.randomElement()
    }

    /// Komentar untuk sesi panjang yang baru selesai (sekali per sesi).
    private func longSessionLine(within seconds: TimeInterval) -> String? {
        guard let session = focusLog.lastSession,
              session.minutes >= Self.longSessionMinutes,
              Date().timeIntervalSince(session.recordedAt) <= seconds,
              commentedSessionAt != session.recordedAt,
              let line = pick(content.context.longSession) else { return nil }
        commentedSessionAt = session.recordedAt
        return line
    }

    private func followupLine() -> String? {
        let saved = answers
        let matching = content.followups.filter { f in
            f.requires.allSatisfy { saved[$0.key] == $0.value }
        }
        return pick(matching.map(\.text))
    }

    /// Isi placeholder: {name} {time} {minutes} {task} {days} {left} {streak} {session}
    private func fill(_ text: String) -> String {
        var result = text
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        let overdueTask = store.today
            .filter { !$0.isDone }
            .max { store.overdueDays($0) < store.overdueDays($1) }
        var taskTitle = overdueTask?.title ?? "task-mu"
        if taskTitle.count > 22 { taskTitle = String(taskTitle.prefix(21)) + "…" }
        let left = brain.stage.nextThreshold.map { max(0, $0 - focusLog.totalMinutes) } ?? 0
        let values: [String: String] = [
            "name": settings.petName.isEmpty ? "Pomo" : settings.petName,
            "time": formatter.string(from: Date()),
            "minutes": "\(focusLog.todayMinutes)",
            "task": taskTitle,
            "days": "\(overdueTask.map { store.overdueDays($0) } ?? 0)",
            "left": "\(left)",
            "streak": "\(focusLog.streakDays)",
            "session": "\(focusLog.lastSession?.minutes ?? 0)",
        ]
        for (key, value) in values {
            result = result.replacingOccurrences(of: "{\(key)}", with: value)
        }
        return result
    }

    // MARK: - Jawaban

    private var answers: [String: String] {
        UserDefaults.standard.dictionary(forKey: Self.answersKey) as? [String: String] ?? [:]
    }

    private func saveAnswer(_ question: String, _ choice: String) {
        var all = answers
        all[question] = choice
        UserDefaults.standard.set(all, forKey: Self.answersKey)
    }
}
