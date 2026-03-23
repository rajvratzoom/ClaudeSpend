import Foundation

// MARK: - Cost Report Response
// Anthropic Admin API: GET /v1/organizations/cost_report
// Query: starting_at, ending_at, group_by[]=description

struct CostReportResponse: Codable {
    let data: [CostReportEntry]
    let hasMore: Bool?

    enum CodingKeys: String, CodingKey {
        case data
        case hasMore = "has_more"
    }
}

struct CostReportEntry: Codable {
    let startTime: Date
    let endTime: Date
    let costUSD: Double
    /// Model name / description (e.g. "claude-3-5-sonnet-20241022")
    let description: String
    let inputTokens: Int?
    let outputTokens: Int?
    let cacheCreationInputTokens: Int?
    let cacheReadInputTokens: Int?

    enum CodingKeys: String, CodingKey {
        case startTime = "start_time"
        case endTime = "end_time"
        case costUSD = "cost_usd"
        case description
        case inputTokens = "input_tokens"
        case outputTokens = "output_tokens"
        case cacheCreationInputTokens = "cache_creation_input_tokens"
        case cacheReadInputTokens = "cache_read_input_tokens"
    }
}

// MARK: - Aggregated per-day cost (computed from raw entries)
struct DailyCostSummary {
    let date: Date          // midnight UTC
    let totalCostUSD: Double
    let inputTokens: Int
    let outputTokens: Int
    let cacheTokens: Int
    let modelBreakdown: [String: Double]
}
