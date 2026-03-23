import Foundation
import SwiftData
import Observation

@Observable
final class AppViewModel {
    // MARK: - Published state

    var summary: SpendSummary = .empty
    var modelShares: [ModelShare] = []
    var dailyHistory: [DailySpend] = []
    var hasAPIKey: Bool = false
    var showSettings: Bool = false
    var isLoading: Bool = false

    var dailyThreshold: Double {
        get { UserDefaults.standard.double(forKey: "dailyThreshold") }
        set { UserDefaults.standard.set(newValue, forKey: "dailyThreshold") }
    }

    var costPollInterval: TimeInterval {
        get {
            let v = UserDefaults.standard.double(forKey: "costPollInterval")
            return v > 0 ? v : PollScheduler.defaultCostInterval
        }
        set { UserDefaults.standard.set(newValue, forKey: "costPollInterval") }
    }

    // MARK: - Internals

    private let api = AnthropicService()
    private let scheduler = PollScheduler()
    private var modelContext: ModelContext?

    // MARK: - Lifecycle

    func onAppear(modelContext: ModelContext) {
        self.modelContext = modelContext
        hasAPIKey = KeychainService.hasAPIKey
        loadHistoryFromStore()

        if hasAPIKey {
            startPolling()
        } else {
            showSettings = true
        }

        Task { await AlertService.requestAuthorization() }
    }

    func startPolling() {
        scheduler.onCostTick = { [weak self] in
            Task { await self?.fetchCost() }
        }
        scheduler.onUsageTick = { [weak self] in
            Task { await self?.fetchUsage() }
        }
        scheduler.start(costInterval: costPollInterval)
    }

    func stopPolling() {
        scheduler.stop()
    }

    // MARK: - API calls

    @MainActor
    func fetchCost() async {
        guard let key = try? KeychainService.readAPIKey() else { return }

        let now = Date()
        let fourteenDaysAgo = now.addingTimeInterval(-14 * 86400)

        do {
            let response = try await api.fetchCostReport(
                startingAt: fourteenDaysAgo,
                endingAt: now,
                apiKey: key
            )
            processCostResponse(response)
            summary.isOffline = false
            summary.isRateLimited = false
            scheduler.restoreDefaultCostInterval()
        } catch AnthropicError.invalidAPIKey {
            hasAPIKey = false
            showSettings = true
        } catch AnthropicError.rateLimited {
            summary.isRateLimited = true
            scheduler.backOffCost()
        } catch AnthropicError.networkOffline {
            summary.isOffline = true
        } catch {
            print("Cost fetch error: \(error)")
        }
    }

    @MainActor
    func fetchUsage() async {
        guard let key = try? KeychainService.readAPIKey() else { return }

        let now = Date()
        let startOfToday = Calendar.current.startOfDay(for: now)

        do {
            let response = try await api.fetchUsageReport(
                startingAt: startOfToday,
                endingAt: now,
                apiKey: key
            )
            processUsageResponse(response)
            summary.isOffline = false
        } catch AnthropicError.networkOffline {
            summary.isOffline = true
        } catch {
            print("Usage fetch error: \(error)")
        }
    }

    // MARK: - API key management

    @MainActor
    func saveAPIKey(_ key: String) async throws {
        try await api.validateKey(key)
        try KeychainService.saveAPIKey(key)
        hasAPIKey = true
        showSettings = false
        startPolling()
    }

    func deleteAPIKey() {
        try? KeychainService.deleteAPIKey()
        hasAPIKey = false
        stopPolling()
        summary = .empty
        modelShares = []
    }

    // MARK: - Data processing

    private func processCostResponse(_ response: CostReportResponse) {
        let calendar = Calendar(identifier: .gregorian)
        var byDay: [Date: (cost: Double, models: [String: Double], input: Int, output: Int, cache: Int)] = [:]

        for entry in response.data {
            let day = calendar.startOfDay(for: entry.startTime)
            var existing = byDay[day] ?? (0, [:], 0, 0, 0)
            existing.cost += entry.costUSD
            existing.models[entry.description, default: 0] += entry.costUSD
            existing.input += entry.inputTokens ?? 0
            existing.output += entry.outputTokens ?? 0
            existing.cache += (entry.cacheCreationInputTokens ?? 0) + (entry.cacheReadInputTokens ?? 0)
            byDay[day] = existing
        }

        // Persist to SwiftData
        if let ctx = modelContext {
            for (day, data) in byDay {
                let descriptor = FetchDescriptor<DailySpend>(
                    predicate: #Predicate { $0.date == day }
                )
                let existing = try? ctx.fetch(descriptor).first
                let record = existing ?? DailySpend(date: day)
                record.totalCostUSD = data.cost
                record.inputTokens = data.input
                record.outputTokens = data.output
                record.cacheTokens = data.cache
                record.modelBreakdown = data.models
                record.fetchedAt = .now
                if existing == nil { ctx.insert(record) }
            }
            try? ctx.save()
            pruneOldRecords(ctx: ctx)
        }

        loadHistoryFromStore()
        recomputeSummary()
        recomputeModelShares()
        summary.lastUpdated = .now

        // Check threshold
        AlertService.checkThreshold(currentSpend: summary.todayCostUSD, threshold: dailyThreshold)
    }

    private func processUsageResponse(_ response: UsageReportResponse) {
        // Usage data enriches today's token counts — update in memory only
        // (cost data drives persisted records)
        summary.lastUpdated = .now
    }

    // MARK: - Computed summaries

    private func recomputeSummary() {
        let today = Calendar.current.startOfDay(for: .now)
        let todayCost = dailyHistory.first { Calendar.current.isDate($0.date, inSameDayAs: today) }?.totalCostUSD ?? 0

        let now = Date()
        let startOfMonth = Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: now))!
        let monthCost = dailyHistory
            .filter { $0.date >= startOfMonth }
            .reduce(0) { $0 + $1.totalCostUSD }

        let sevenDaysAgo = now.addingTimeInterval(-7 * 86400)
        let weekSpends = dailyHistory.filter { $0.date >= sevenDaysAgo }
        let weekAvg = weekSpends.isEmpty ? 0 : weekSpends.reduce(0) { $0 + $1.totalCostUSD } / Double(weekSpends.count)

        let daysInMonth = Calendar.current.range(of: .day, in: .month, for: now)?.count ?? 30
        let dayOfMonth = Calendar.current.component(.day, from: now)
        let forecast = dayOfMonth > 0 ? (monthCost / Double(dayOfMonth)) * Double(daysInMonth) : 0

        summary.todayCostUSD = todayCost
        summary.monthCostUSD = monthCost
        summary.weekDailyAverage = weekAvg
        summary.monthEndForecast = forecast
    }

    private func recomputeModelShares() {
        let today = Calendar.current.startOfDay(for: .now)
        guard let todayRecord = dailyHistory.first(where: { Calendar.current.isDate($0.date, inSameDayAs: today) }) else {
            modelShares = []
            return
        }

        let breakdown = todayRecord.modelBreakdown
        let total = breakdown.values.reduce(0, +)
        guard total > 0 else { modelShares = []; return }

        let sorted = breakdown.sorted { $0.value > $1.value }
        var shares: [ModelShare] = []

        for (index, (name, cost)) in sorted.enumerated() {
            if index < 4 {
                shares.append(ModelShare(name: name, costUSD: cost, fraction: cost / total))
            } else {
                // Collapse into "Other"
                if let otherIdx = shares.firstIndex(where: { $0.name == "Other" }) {
                    let existing = shares[otherIdx]
                    let newCost = existing.costUSD + cost
                    shares[otherIdx] = ModelShare(name: "Other", costUSD: newCost, fraction: newCost / total)
                } else {
                    shares.append(ModelShare(name: "Other", costUSD: cost, fraction: cost / total))
                }
            }
        }

        modelShares = shares
    }

    private func loadHistoryFromStore() {
        guard let ctx = modelContext else { return }
        let descriptor = FetchDescriptor<DailySpend>(
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        dailyHistory = (try? ctx.fetch(descriptor)) ?? []
        recomputeSummary()
        recomputeModelShares()
    }

    private func pruneOldRecords(ctx: ModelContext) {
        let cutoff = Date().addingTimeInterval(-90 * 86400)
        let descriptor = FetchDescriptor<DailySpend>(
            predicate: #Predicate { $0.date < cutoff }
        )
        if let old = try? ctx.fetch(descriptor) {
            old.forEach { ctx.delete($0) }
            try? ctx.save()
        }
    }
}
