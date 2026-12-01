import SwiftUI

/// Isi panel: timer di atas, list task di bawah.
struct PetMenuView: View {
    @ObservedObject var store: TaskStore

    var body: some View {
        VStack(spacing: 0) {
            TimerPlaceholderView()
                .padding(12)
            Divider()
            TaskListView(store: store)
        }
        .frame(width: TaskPanelController.size.width, height: TaskPanelController.size.height)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

/// Diganti timer asli di langkah 3.
private struct TimerPlaceholderView: View {
    var body: some View {
        VStack(spacing: 6) {
            Text("25:00")
                .font(.system(size: 36, weight: .semibold, design: .rounded))
                .monospacedDigit()
            Button("Mulai Fokus") {}
                .disabled(true)
            Text("Timer menyusul di langkah 3")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct TaskListView: View {
    @ObservedObject var store: TaskStore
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
                        TaskRow(task: task, store: store)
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
    @ObservedObject var store: TaskStore

    @State private var isEditing = false
    @State private var draft = ""
    @FocusState private var fieldFocused: Bool

    private var otherList: TaskList { task.list == .today ? .later : .today }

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
                Text(task.title)
                    .strikethrough(task.isDone)
                    .foregroundStyle(task.isDone ? Color.secondary : Color.primary)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture(count: 2) { startEdit() }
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
        .contextMenu {
            Button("Ubah") { startEdit() }
            Button(task.list == .today ? "Pindah ke Nanti" : "Pindah ke Hari ini") {
                store.move(task, to: otherList)
            }
            Divider()
            Button("Hapus", role: .destructive) { store.delete(task) }
        }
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
