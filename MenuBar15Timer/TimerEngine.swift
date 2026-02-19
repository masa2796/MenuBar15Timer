import AppKit
import Combine
import Foundation

@MainActor
final class TimerEngine: ObservableObject {
    enum State {
        case idle
        case running
        case paused
        case finished
    }

    private enum Config {
        static let defaultMinutes = 15
        static let maxMinutes = 180
        static let durationKey = "timer.configuredDurationSeconds"
    }

    @Published private(set) var state: State = .idle
    @Published private(set) var remaining: TimeInterval
    @Published private(set) var configuredDuration: TimeInterval

    private var startedAt: Date?
    private var pausedAt: Date?
    private var accumulatedPause: TimeInterval = 0
    private var updateCancellable: AnyCancellable?
    private var finishedNotificationSent = false

    init() {
        let defaultDuration = TimeInterval(Config.defaultMinutes * 60)
        let savedDuration = UserDefaults.standard.double(forKey: Config.durationKey)
        let initialDuration = savedDuration > 0 ? min(savedDuration, TimeInterval(Config.maxMinutes * 60)) : defaultDuration

        configuredDuration = initialDuration
        remaining = initialDuration
    }

    var progress: Double {
        guard configuredDuration > 0 else { return 0 }
        let elapsed = configuredDuration - remaining
        return min(max(elapsed / configuredDuration, 0), 1)
    }

    var isRunning: Bool {
        state == .running
    }

    var configuredMinutes: Int {
        Int(configuredDuration) / 60
    }

    var configuredSecondsPart: Int {
        Int(configuredDuration) % 60
    }

    var formattedRemaining: String {
        let clamped = max(0, Int(remaining.rounded(.down)))
        let minutes = clamped / 60
        let seconds = clamped % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    func setConfiguredMinutes(_ minutes: Int) {
        setConfiguredDuration(minutes: minutes, seconds: 0)
    }

    func setConfiguredDuration(minutes: Int, seconds: Int) {
        let clampedMinutes = min(max(minutes, 0), Config.maxMinutes)
        let clampedSeconds = min(max(seconds, 0), 59)
        var totalSeconds = clampedMinutes * 60 + clampedSeconds
        totalSeconds = min(max(totalSeconds, 1), Config.maxMinutes * 60)
        let newDuration = TimeInterval(totalSeconds)

        configuredDuration = newDuration
        UserDefaults.standard.set(newDuration, forKey: Config.durationKey)

        if state == .idle || state == .finished {
            remaining = newDuration
            if state == .finished {
                state = .idle
            }
        }
    }

    func start() {
        switch state {
        case .idle, .finished:
            startedAt = Date()
            pausedAt = nil
            accumulatedPause = 0
            remaining = configuredDuration
            finishedNotificationSent = false
            state = .running
            attachTicker()
            tick()
        case .paused:
            resume()
        case .running:
            break
        }
    }

    func pauseOrResume() {
        switch state {
        case .running:
            pause()
        case .paused:
            resume()
        default:
            break
        }
    }

    func reset() {
        detachTicker()
        state = .idle
        startedAt = nil
        pausedAt = nil
        accumulatedPause = 0
        remaining = configuredDuration
        finishedNotificationSent = false
    }

    private func pause() {
        guard state == .running else { return }
        pausedAt = Date()
        state = .paused
        detachTicker()
    }

    private func resume() {
        guard state == .paused else { return }
        if let pausedAt {
            accumulatedPause += Date().timeIntervalSince(pausedAt)
        }
        self.pausedAt = nil
        state = .running
        attachTicker()
        tick()
    }

    private func attachTicker() {
        detachTicker()
        updateCancellable = Timer.publish(every: 0.25, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                Task { @MainActor in
                    self?.tick()
                }
            }
    }

    private func detachTicker() {
        updateCancellable?.cancel()
        updateCancellable = nil
    }

    private func tick() {
        guard state == .running, let startedAt else { return }
        let elapsed = Date().timeIntervalSince(startedAt) - accumulatedPause
        let newRemaining = max(0, configuredDuration - elapsed)

        if abs(newRemaining - remaining) >= 0.05 {
            remaining = newRemaining
        }

        if newRemaining <= 0 {
            remaining = 0
            state = .finished
            detachTicker()
            notifyFinishedIfNeeded()
        }
    }

    private func notifyFinishedIfNeeded() {
        guard !finishedNotificationSent else { return }
        finishedNotificationSent = true
        NotificationManager.shared.sendTimerFinishedNotification()
        NSSound.beep()
    }
}
