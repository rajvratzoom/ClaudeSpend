import Foundation

/// Plain struct shared with future iOS widget extension — no AppKit/UIKit imports
struct ModelShare: Codable, Identifiable, Equatable {
    var id: String { name }
    var name: String
    var costUSD: Double
    var fraction: Double  // 0.0 – 1.0 proportion of total spend
}
