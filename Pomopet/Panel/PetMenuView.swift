import SwiftUI

/// Isi panel: timer di atas, list task di bawah.
/// Objek data (TaskStore, TimerEngine, FocusLog, AppSettings) masuk lewat environmentObject.
struct PetMenuView: View {
    var body: some View {
        VStack(spacing: 0) {
            TimerView()
                .padding(12)
            AgentListView()
            Divider()
            TaskListView()
        }
        .frame(width: TaskPanelController.size.width, height: TaskPanelController.size.height)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

/// Agent coding yang sedang aktif (dari integrasi `pomopet://agent`).
private struct AgentListView: View {
    @EnvironmentObject private var agents: AgentHub

    var body: some View {
        if !agents.agents.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(agents.agents) { agent in
                    HStack(spacing: 6) {
                        Image(systemName: agent.state == .waiting ? "hand.raised.fill" : "gearshape.fill")
                            .foregroundStyle(agent.state == .waiting ? Color.orange : Color.indigo)
                        Text(agent.name).lineLimit(1)
                        Spacer()
                        Text(agent.state == .waiting ? "menunggu" : "bekerja")
                            .foregroundStyle(.secondary)
                        Text(agent.since, style: .timer)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    .font(.caption)
                }
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 8)
        }
    }
}

private struct TaskListView: View {
    @EnvironmentObject private var store: TaskStore
    @State private var list: TaskList = .today
    @State private var newTitle = ""

    var body: some View {
        VStack(spacing: 8) {
            Picker("", selection: $list) {
                Text("Hari ini (\(store.openCount(in: .today)))").tag(TaskList.today)
                Text("Nanti (\(store.openCount(in: .later)))").tag(TaskList.later)
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            TextField(list == .today ? "Tambah task hari ini…" : "Tambah task nanti…",
                      text: $newTitle)
                .textFieldStyle(.roundedBorder)
                .onSubmit {
                    store.add(title: newTitle, to: list)
                    newTitle = ""
                }

            if let error = store.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .onTapGesture { store.errorMessage = nil }
            }

            let tasks = store.tasks(in: list)
            if tasks.isEmpty {
                Spacer()
                Text(list == .today ? "Belum ada task hari ini" : "Backlog kosong")
                    .foregroundStyle(.secondary)
                Spacer()
            } else {
                List {
                    ForEach(tasks) { task in
                        TaskRow(task: task)
                    }
                    .onMove { source, destination in
                        store.reorder(in: list, from: source, to: destination)
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .padding(12)
    }
}

private struct TaskRow: View {
    let task: TaskItem
    @EnvironmentObject private var store: TaskStore
    @EnvironmentObject private var timer: TimerEngine

    @State private var isEditing = false
    @State private var draft = ""
    @State private var hovering = false
    @FocusState private var fieldFocused: Bool

    private var otherList: TaskList { task.list == .today ? .later : .today }
    private var isAttached: Bool { task.id != nil && timer.taskId == task.id }

    var body: some View {
        HStack(spacing: 8) {
            Button {
                store.toggleDone(task)
            } label: {
                Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(task.isDone ? Color.green : Color.secondary)
            }
            .buttonStyle(.plain)

            if isEditing {
                TextField("", text: $draft)
                    .textFieldStyle(.plain)
                    .focused($fieldFocused)
                    .onSubmit { commitEdit() }
                    .onAppear { fieldFocused = true }
                    .onChange(of: fieldFocused) { _, focused in
                        if !focused { commitEdit() }
                    }
            } else {
                VStack(alignment: .leading, spacing: 1) {
                    Text(task.title)
                        .strikethrough(task.isDone)
                        .foregroundStyle(task.isDone ? Color.secondary : Color.primary)
                        .fontWeight(isAttached ? .semibold : .regular)
                        .lineLimit(2)
                    let overdue = store.overdueDays(task)
                    if overdue > 0 {
                        Text("tertunda \(overdue) hari")
                            .font(.caption2)
                            .foregroundStyle(overdue > 3 ? Color.red : Color.orange)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
                .onTapGesture(count: 2) { startEdit() }
            }

            if isAttached {
                Image(systemName: "pin.fill")
                    .foregroundStyle(.orange)
                    .help("Sedang difokuskan")
            } else if hovering && canFocus {
                Button {
                    if let id = task.id { timer.focus(on: id) }
                } label: {
                    Image(systemName: timer.phase == .focus ? "pin" : "play.circle")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help(timer.phase == .focus ? "Tempel ke timer" : "Mulai fokus untuk task ini")
            }

            Button {
                store.move(task, to: otherList)
            } label: {
                Image(systemName: task.list == .today ? "tray.and.arrow.down" : "sun.max")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help(task.list == .today ? "Pindah ke Nanti" : "Pindah ke Hari ini")
        }
        .padding(.vertical, 2)
        .onHover { hovering = $0 }
        .contextMenu {
            if canFocus {
                Button(timer.phase == .focus ? "Tempel ke timer" : "Mulai fokus") {
                    if let id = task.id { timer.focus(on: id) }
                }
            }
            Button("Ubah") { startEdit() }
            Button(task.list == .today ? "Pindah ke Nanti" : "Pindah ke Hari ini") {
                store.move(task, to: otherList)
            }
            Divider()
            Button("Hapus", role: .destructive) { store.delete(task) }
        }
    }

    private var canFocus: Bool {
        !task.isDone && (timer.phase == .idle || timer.phase == .focus)
    }

    private func startEdit() {
        draft = task.title
        isEditing = true
    }

    private func commitEdit() {
        guard isEditing else { return }
        isEditing = false
        store.rename(task, to: draft)
    }
}
