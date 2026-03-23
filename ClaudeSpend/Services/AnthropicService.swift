import Foundation

enum AnthropicError: Error, LocalizedError {
    case invalidAPIKey
    case rateLimited
    case networkOffline
    case invalidResponse(Int)
    case decodingFailed(Error)
    case noAPIKey

    var errorDescription: String? {
        switch self {
        case .invalidAPIKey: return "Invalid API key — must start with sk-ant-admin..."
        case .rateLimited: return "Rate limited by Anthropic API"
        case .networkOffline: return "Network offline"
        case .invalidResponse(let code): return "HTTP \(code)"
        case .decodingFailed(let e): return "Decoding failed: \(e)"
        case .noAPIKey: return "No API key configured"
        }
    }
}

actor AnthropicService {
    private let baseURL = "https://api.anthropic.com"
    private let apiVersion = "2023-06-01"

    private lazy var decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    // MARK: - Cost Report (14 days, group by description/model)

    func fetchCostReport(startingAt: Date, endingAt: Date, apiKey: String) async throws -> CostReportResponse {
        var components = URLComponents(string: "\(baseURL)/v1/organizations/cost_report")!
        components.queryItems = [
            .init(name: "starting_at", value: ISO8601DateFormatter().string(from: startingAt)),
            .init(name: "ending_at", value: ISO8601DateFormatter().string(from: endingAt)),
            .init(name: "group_by[]", value: "description")
        ]
        let request = makeRequest(url: components.url!, apiKey: apiKey)
        return try await perform(request: request)
    }

    // MARK: - Usage Report (today, hourly, group by model)

    func fetchUsageReport(startingAt: Date, endingAt: Date, apiKey: String) async throws -> UsageReportResponse {
        var components = URLComponents(string: "\(baseURL)/v1/organizations/usage_report/messages")!
        components.queryItems = [
            .init(name: "starting_at", value: ISO8601DateFormatter().string(from: startingAt)),
            .init(name: "ending_at", value: ISO8601DateFormatter().string(from: endingAt)),
            .init(name: "bucket_width", value: "1h"),
            .init(name: "group_by[]", value: "model")
        ]
        let request = makeRequest(url: components.url!, apiKey: apiKey)
        return try await perform(request: request)
    }

    // MARK: - Validation

    func validateKey(_ key: String) async throws {
        let now = Date()
        let yesterday = now.addingTimeInterval(-86400)
        _ = try await fetchCostReport(startingAt: yesterday, endingAt: now, apiKey: key)
    }

    // MARK: - Private helpers

    private func makeRequest(url: URL, apiKey: String) -> URLRequest {
        var req = URLRequest(url: url)
        req.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        req.setValue(apiVersion, forHTTPHeaderField: "anthropic-version")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.timeoutInterval = 30
        return req
    }

    private func perform<T: Decodable>(request: URLRequest) async throws -> T {
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            if (error as NSError).domain == NSURLErrorDomain {
                throw AnthropicError.networkOffline
            }
            throw error
        }

        guard let http = response as? HTTPURLResponse else {
            throw AnthropicError.networkOffline
        }

        switch http.statusCode {
        case 200...299:
            do {
                return try decoder.decode(T.self, from: data)
            } catch {
                throw AnthropicError.decodingFailed(error)
            }
        case 401:
            throw AnthropicError.invalidAPIKey
        case 429:
            throw AnthropicError.rateLimited
        default:
            throw AnthropicError.invalidResponse(http.statusCode)
        }
    }
}
