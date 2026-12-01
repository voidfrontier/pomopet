import SwiftUI

struct TimerView: View {
    @EnvironmentObject private var timer: TimerEngine
    @EnvironmentObject private var focusLog: FocusLog
    @EnvironmentObject private var store: TaskStore
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        VStack(spacing: 6) {
            Text(phaseLabel)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)

            Text(timeString)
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
        case .breakTime: return timer.isPaused ? "Istirahat (dijeda)" : "Istirahat"
        }
    }

    private var timeString: String {
        let seconds = timer.phase == .idle
            ? settings.focusMinutes * 60
            : Int(timer.remaining.rounded(.up))
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    private var statsLine: String {
        "Fokus hari ini \(focusLog.todayMinutes) mnt · total \(focusLog.totalMinutes) mnt"
    }
}
