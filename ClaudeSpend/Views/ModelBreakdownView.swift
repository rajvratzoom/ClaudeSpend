import SwiftUI

struct ModelBreakdownView: View {
    let shares: [ModelShare]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("BY MODEL")
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
                .padding(.bottom, 6)

            if shares.isEmpty {
                Text("No data")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            } else {
                ForEach(shares) { share in
                    ModelRow(share: share)
                }
            }
        }
    }
}

private struct ModelRow: View {
    let share: ModelShare

    // Shorten model names for display (e.g. "claude-3-5-sonnet-20241022" → "claude-3.5-sonnet")
    private var displayName: String {
        share.name
            .replacingOccurrences(of: #"-\d{8}$"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: "claude-", with: "")
    }

    var body: some View {
        HStack(spacing: 6) {
            Text(displayName)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .frame(width: 110, alignment: .leading)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.secondary.opacity(0.15))
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.accentColor.opacity(0.6))
                        .frame(width: geo.size.width * share.fraction)
                }
            }
            .frame(height: 6)

            Text(share.costUSD.formatted(.currency(code: "USD").precision(.fractionLength(2))))
                .font(.system(size: 12, weight: .medium, design: .monospaced))
                .frame(width: 54, alignment: .trailing)
        }
        .padding(.vertical, 3)
    }
}
