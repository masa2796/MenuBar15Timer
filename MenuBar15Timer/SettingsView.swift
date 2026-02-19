import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var loginManager: LaunchAtLoginManager

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Preferences")
                .font(.headline)

            Toggle("Launch at Login", isOn: Binding(
                get: { loginManager.isEnabled },
                set: { loginManager.setEnabled($0) }
            ))

            if let error = loginManager.lastErrorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
