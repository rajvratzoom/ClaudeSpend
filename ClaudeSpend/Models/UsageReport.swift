import Foundation

// MARK: - Usage Report Response
// Anthropic Admin API: GET /v1/organizations/usage_report/messages
// Query: starting_at, ending_at, bucket_width=1h, group_by[]=model

struct UsageReportResponse: Codable {
    let data: [UsageReportEntry]
    let hasMore: Bool?

    enum CodingKeys: String, CodingKey {
        case data
        case hasMore = "has_more"
    }
}

struct UsageReportEntry: Codable {
    /// Bucket start timestamp
    let timestamp: Date
    let model: String
    let inputTokens: Int
    let outputTokens: Int
    let cacheCreationInputTokens: Int
    let cacheReadInputTokens: Int

    enum CodingKeys: String, CodingKey {
        case timestamp
        case model
        case inputTokens = "input_tokens"
        case outputTokens = "output_tokens"
        case cacheCreationInputTokens = "cache_creation_input_tokens"
        case cacheReadInputTokens = "cache_read_input_tokens"
    }
}

// MARK: - Aggregated token counts for today (computed from hourly buckets)
struct TodayUsageSummary {
    let totalInputTokens: Int
    let totalOutputTokens: Int
    let totalCacheTokens: Int
    let byModel: [String: (input: Int, output: Int)]
}
