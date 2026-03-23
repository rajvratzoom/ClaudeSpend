import Foundation
import SwiftData

@Model
final class DailySpend {
    /// Midnight UTC for this day
    var date: Date
    var totalCostUSD: Double
    var inputTokens: Int
    var outputTokens: Int
    var cacheTokens: Int
    /// JSON encoded [String: Double] — model name → cost
    var modelBreakdownData: Data
    var fetchedAt: Date

    init(
        date: Date,
        totalCostUSD: Double = 0,
        inputTokens: Int = 0,
        outputTokens: Int = 0,
        cacheTokens: Int = 0,
        modelBreakdownData: Data = Data(),
        fetchedAt: Date = .now
    ) {
        self.date = date
        self.totalCostUSD = totalCostUSD
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
        self.cacheTokens = cacheTokens
        self.modelBreakdownData = modelBreakdownData
        self.fetchedAt = fetchedAt
    }

    var modelBreakdown: [String: Double] {
        get {
            (try? JSONDecoder().decode([String: Double].self, from: modelBreakdownData)) ?? [:]
        }
        set {
            modelBreakdownData = (try? JSONEncoder().encode(newValue)) ?? Data()
        }
    }
}
