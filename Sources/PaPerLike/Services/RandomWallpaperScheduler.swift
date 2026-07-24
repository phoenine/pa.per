import AppKit

@MainActor
final class RandomWallpaperScheduler {
    private var wakeObserver: NSObjectProtocol?
    private var timer: Timer?
    private var isRunningTask = false

    func start(frequency: RandomWallpaperFrequency, action: @escaping @MainActor () -> Void) {
        stop()

        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.runAfterWake(action)
            }
        }

        guard let interval = frequency.interval else { return }
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.run(action)
            }
        }
    }

    func stop() {
        if let wakeObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(wakeObserver)
        }
        wakeObserver = nil
        timer?.invalidate()
        timer = nil
        isRunningTask = false
    }

    private func runAfterWake(_ action: @escaping @MainActor () -> Void) {
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            run(action)
        }
    }

    private func run(_ action: @escaping @MainActor () -> Void) {
        guard !isRunningTask else { return }
        isRunningTask = true
        action()
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            isRunningTask = false
        }
    }
}
