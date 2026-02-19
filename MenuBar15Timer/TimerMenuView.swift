import SwiftUI

struct TimerMenuView: View {
    @EnvironmentObject private var timer: TimerEngine
    @EnvironmentObject private var loginManager: LaunchAtLoginManager
    @EnvironmentObject private var appearanceManager: WindowAppearanceManager

    @State private var inputMinutes = "15"
    @State private var inputSeconds = "00"

    private var canEditDuration: Bool {
        timer.state != .running && timer.state != .paused
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(timer.formattedRemaining)
                .font(.system(size: 28, weight: .bold, design: .monospaced))
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.vertical, 4)

            HStack(spacing: 6) {
                presetButton(5)
                presetButton(15)
                presetButton(25)
            }
            .disabled(!canEditDuration)

            HStack(spacing: 6) {
                TextField("min", text: $inputMinutes)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 58)
                    .onSubmit(applyInputDuration)

                Text(":")
                    .font(.system(size: 16, weight: .bold, design: .monospaced))

                TextField("sec", text: $inputSeconds)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 58)
                    .onSubmit(applyInputDuration)

                Button("Apply", action: applyInputDuration)
            }
            .disabled(!canEditDuration)

            Text("Set duration (mm:ss)")
                .font(.caption)
                .foregroundStyle(.secondary)

            Divider()

            ColorPicker(
                "Window Color",
                selection: Binding(
                    get: { appearanceManager.color },
                    set: { appearanceManager.setColor($0) }
                ),
                supportsOpacity: false
            )

            HStack(spacing: 8) {
                Text("Window Opacity")
                Slider(
                    value: Binding(
                        get: { appearanceManager.opacity },
                        set: { appearanceManager.setOpacity($0) }
                    ),
                    in: 0.2...1.0
                )
                Text("\(Int(appearanceManager.opacity * 100))%")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(width: 44, alignment: .trailing)
            }

            Divider()

            Button("Start") {
                timer.start()
            }
            .disabled(timer.state == .running || timer.state == .paused)
            .keyboardShortcut("s", modifiers: [])

            Button(timer.state == .paused ? "Resume" : "Pause", action: timer.pauseOrResume)
                .disabled(timer.state != .running && timer.state != .paused)
                .keyboardShortcut("p", modifiers: [])

            Button("Reset", action: timer.reset)
                .keyboardShortcut("r", modifiers: [])

            Divider()

            Toggle("Launch at Login", isOn: Binding(
                get: { loginManager.isEnabled },
                set: { loginManager.setEnabled($0) }
            ))

            if let error = loginManager.lastErrorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q", modifiers: [])
        }
        .padding(12)
        .frame(minWidth: 280)
        .background(appearanceManager.color.opacity(appearanceManager.opacity))
        .onAppear(perform: syncInputsFromTimer)
        .onChange(of: timer.configuredDuration) { _ in
            syncInputsFromTimer()
        }
    }

    private func presetButton(_ minutes: Int) -> some View {
        Button("\(minutes)m") {
            timer.setConfiguredMinutes(minutes)
            syncInputsFromTimer()
        }
        .buttonStyle(.bordered)
    }

    private func applyInputDuration() {
        let minutes = Int(inputMinutes.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
        let seconds = Int(inputSeconds.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
        timer.setConfiguredDuration(minutes: minutes, seconds: seconds)
        syncInputsFromTimer()
    }

    private func syncInputsFromTimer() {
        inputMinutes = String(timer.configuredMinutes)
        inputSeconds = String(format: "%02d", timer.configuredSecondsPart)
    }
}
