import SwiftUI

struct MenuBarLabelView: View {
    @EnvironmentObject private var timer: TimerEngine

    var body: some View {
        HStack(spacing: 6) {
            ProgressRing(progress: timer.progress, isRunning: timer.isRunning)
            Text(timer.formattedRemaining)
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundStyle(timer.isRunning ? .primary : .secondary)
        }
        .padding(.horizontal, 2)
    }
}

private struct ProgressRing: View {
    let progress: Double
    let isRunning: Bool

    var body: some View {
        ZStack {
            Circle()
                .stroke(lineWidth: 2)
                .foregroundStyle(.quaternary)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .foregroundStyle(isRunning ? .green : .gray)
                .rotationEffect(.degrees(-90))
        }
        .frame(width: 12, height: 12)
        .animation(.linear(duration: 0.2), value: progress)
    }
}
