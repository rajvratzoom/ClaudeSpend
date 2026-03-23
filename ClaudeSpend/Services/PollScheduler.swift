import Foundation
import Combine

/// Fires two recurring timers: a fast one for usage (60s) and a slow one for cost (user-configurable, default 300s).
final class PollScheduler {
    // Intervals
    static let usageInterval: TimeInterval = 60
    static let defaultCostInterval: TimeInterval = 300
    static let maxBackoffInterval: TimeInterval = 600

    private var usageTimer: AnyCancellable?
    private var costTimer: AnyCancellable?
    private var costInterval: TimeInterval = defaultCostInterval

    var onUsageTick: (() -> Void)?
    var onCostTick: (() -> Void)?

    // MARK: - Start / Stop

    func start(costInterval: TimeInterval = defaultCostInterval) {
        self.costInterval = costInterval
        startUsageTimer()
        startCostTimer()
        // Fire immediately on start
        onUsageTick?()
        onCostTick?()
    }

    func stop() {
        usageTimer?.cancel()
        costTimer?.cancel()
    }

    func resetCostInterval(_ interval: TimeInterval) {
        costInterval = min(interval, Self.maxBackoffInterval)
        startCostTimer()
    }

    // MARK: - Rate-limit backoff

    func backOffCost() {
        let doubled = min(costInterval * 2, Self.maxBackoffInterval)
        resetCostInterval(doubled)
    }

    func restoreDefaultCostInterval() {
        resetCostInterval(defaultCostInterval)
    }

    // MARK: - Private

    private func startUsageTimer() {
        usageTimer?.cancel()
        usageTimer = Timer.publish(every: Self.usageInterval, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in self?.onUsageTick?() }
    }

    private func startCostTimer() {
        costTimer?.cancel()
        costTimer = Timer.publish(every: costInterval, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in self?.onCostTick?() }
    }
}
