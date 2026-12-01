import SwiftUI

struct TimerView: View {
    @EnvironmentObject private var timer: TimerEngine
    @EnvironmentObject private var focusLog: FocusLog
    @EnvironmentObject private var store: TaskStore
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var focusMode: FocusModeController

    var body: some View {
        VStack(spacing: 6) {
            Text(phaseLabel)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)

            Text(timer.remainingString)
                .font(.system(size: 36, weight: .semibold, design: .rounded))
                .monospacedDigit()

            if timer.phase != .idle {
                ProgressView(value: timer.progress)
                    .progressViewStyle(.linear)
                    .tint(timer.phase == .focus ? .orange : .teal)
                    .frame(width: 180)
            }

            if let task = store.task(id: timer.taskId) {
                HStack(spacing: 4) {
                    Image(systemName: "pin.fill")
                    Text(task.title).lineLimit(1)
                    Button {
                        timer.detachTask()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                    }
                    .buttonStyle(.plain)
                    .help("Lepas task dari timer")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: 260)
            }

            controls

            if focusMode.dndActive {
                Label("Do Not Disturb aktif", systemImage: "moon.fill")
                    .font(.caption2)
                    .foregroundStyle(.indigo)
            }

            Text(timer.message ?? statsLine)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var controls: some View {
        HStack(spacing: 8) {
            switch timer.phase {
            case .idle:
                Button("Mulai Fokus") { timer.startFocus() }
            case .focus:
                Button(timer.isPaused ? "Lanjut" : "Jeda") { timer.togglePause() }
                Button("Stop") { timer.stop() }
            case .breakReady:
                Button("Mulai istirahat") { timer.startBreak() }
                    .buttonStyle(.borderedProminent)
                Button("Lewati") { timer.skipBreak() }
            case .breakTime:
                Button(timer.isPaused ? "Lanjut" : "Jeda") { timer.togglePause() }
                Button("Lewati") { timer.skipBreak() }
            }
        }
        .controlSize(.regular)
    }

    private var phaseLabel: String {
        switch timer.phase {
        case .idle: return "Siap fokus"
        case .focus: return timer.isPaused ? "Fokus (dijeda)" : "Fokus"
        case .breakReady: return timer.isLongBreak ? "Waktunya istirahat panjang ☕" : "Waktunya istirahat ☕"
        case .breakTime:
            let name = timer.isLongBreak ? "Istirahat panjang" : "Istirahat"
            return timer.isPaused ? "\(name) (dijeda)" : name
        }
    }

    private var statsLine: String {
        "Hari ini \(focusLog.todayMinutes) mnt · \(timer.cycleLabel) · total \(focusLog.totalMinutes) mnt"
    }
}
