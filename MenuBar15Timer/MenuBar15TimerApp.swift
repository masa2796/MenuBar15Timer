import SwiftUI

@main
struct MenuBar15TimerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            SettingsView()
                .environmentObject(AppServices.shared.loginManager)
                .frame(width: 320)
                .padding()
        }
    }
}
