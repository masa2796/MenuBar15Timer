import AppKit
import Combine
import SwiftUI
import UserNotifications

@MainActor
final class AppServices {
    static let shared = AppServices()

    let timerEngine = TimerEngine()
    let loginManager = LaunchAtLoginManager()
    let appearanceManager = WindowAppearanceManager()

    private init() {}
}

@MainActor
final class StatusBarPanelController: NSObject {
    private let services: AppServices
    private var statusItem: NSStatusItem?
    private var panel: NSPanel?
    private var cancellables = Set<AnyCancellable>()
    private var isAlertAnimating = false
    private var statusAlertTask: Task<Void, Never>?

    init(services: AppServices) {
        self.services = services
        super.init()
    }

    func start() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.target = self
        item.button?.action = #selector(togglePanel)
        item.button?.sendAction(on: [.leftMouseUp])
        item.button?.font = .monospacedDigitSystemFont(ofSize: 12, weight: .semibold)
        statusItem = item

        services.timerEngine.$remaining
            .combineLatest(services.timerEngine.$state)
            .receive(on: RunLoop.main)
            .sink { [weak self] _, _ in
                self?.updateStatusTitle()
            }
            .store(in: &cancellables)

        services.timerEngine.$state
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] state in
                guard state == .finished else { return }
                self?.handleTimerFinishedAlert()
            }
            .store(in: &cancellables)

        services.appearanceManager.$red
            .combineLatest(
                services.appearanceManager.$green,
                services.appearanceManager.$blue,
                services.appearanceManager.$opacity
            )
            .receive(on: RunLoop.main)
            .sink { [weak self] _, _, _, _ in
                self?.applyPanelAppearance()
            }
            .store(in: &cancellables)

        updateStatusTitle()
    }

    private func updateStatusTitle() {
        guard !isAlertAnimating else { return }
        statusItem?.button?.title = services.timerEngine.formattedRemaining
    }

    @objc private func togglePanel() {
        guard let panel else {
            showPanel()
            return
        }

        if panel.isVisible {
            panel.orderOut(nil)
        } else {
            showPanel()
        }
    }

    private func showPanel() {
        let panel = makePanelIfNeeded()
        position(panel)
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func makePanelIfNeeded() -> NSPanel {
        if let panel {
            return panel
        }

        let content = TimerMenuView()
            .environmentObject(services.timerEngine)
            .environmentObject(services.loginManager)
            .environmentObject(services.appearanceManager)

        let hosting = NSHostingController(rootView: content)
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 300, height: 420),
            styleMask: [.titled, .closable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        panel.title = "Timer"
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isMovableByWindowBackground = true
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.minSize = NSSize(width: 280, height: 380)
        panel.isOpaque = false
        panel.hasShadow = true
        panel.contentViewController = hosting

        self.panel = panel
        applyPanelAppearance()
        return panel
    }

    private func applyPanelAppearance() {
        guard let panel else { return }
        panel.backgroundColor = services.appearanceManager.panelBackgroundColor
    }

    private func handleTimerFinishedAlert() {
        flashPanelBackground()
        playAttentionSound()
        startStatusItemAlertAnimation()
    }

    private func flashPanelBackground() {
        guard let panel else { return }
        let original = services.appearanceManager.panelBackgroundColor
        let flash = NSColor.systemRed.withAlphaComponent(max(services.appearanceManager.opacity, 0.75))
        panel.backgroundColor = flash

        DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) { [weak panel] in
            panel?.backgroundColor = original
        }
    }

    private func playAttentionSound() {
        for idx in 0..<3 {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(idx) * 0.45) {
                NSSound.beep()
            }
        }
    }

    private func startStatusItemAlertAnimation() {
        statusAlertTask?.cancel()
        statusAlertTask = Task { @MainActor in
            isAlertAnimating = true
            defer {
                isAlertAnimating = false
                updateStatusTitle()
            }

            for index in 0..<10 {
                if Task.isCancelled { return }
                let text = index.isMultiple(of: 2) ? "⏰ TIME UP" : services.timerEngine.formattedRemaining
                statusItem?.button?.title = text
                try? await Task.sleep(nanoseconds: 350_000_000)
            }
        }
    }

    private func position(_ panel: NSPanel) {
        guard
            let button = statusItem?.button,
            let buttonWindow = button.window,
            let screen = buttonWindow.screen ?? NSScreen.main
        else {
            panel.center()
            return
        }

        let anchor = buttonWindow.convertToScreen(button.frame)
        let panelSize = panel.frame.size
        let visible = screen.visibleFrame

        var x = anchor.midX - (panelSize.width / 2)
        var y = anchor.minY - panelSize.height - 8

        x = max(visible.minX + 8, min(x, visible.maxX - panelSize.width - 8))
        if y < visible.minY + 8 {
            y = visible.minY + 8
        }

        panel.setFrameOrigin(NSPoint(x: x, y: y))
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var panelController: StatusBarPanelController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        NotificationManager.shared.requestAuthorizationIfNeeded()

        let controller = StatusBarPanelController(services: AppServices.shared)
        controller.start()
        panelController = controller
    }
}
