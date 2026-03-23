import Foundation

/// Plain struct shared with future iOS widget extension — no AppKit/UIKit imports
struct SpendSummary: Codable, Equatable {
    var todayCostUSD: Double
    var monthCostUSD: Double
    var weekDailyAverage: Double
    var monthEndForecast: Double
    var lastUpdated: Date?
    var isOffline: Bool
    var isRateLimited: Bool

    static let empty = SpendSummary(
        todayCostUSD: 0,
        monthCostUSD: 0,
        weekDailyAverage: 0,
        monthEndForecast: 0,
        lastUpdated: nil,
        isOffline: false,
        isRateLimited: false
    )
}
