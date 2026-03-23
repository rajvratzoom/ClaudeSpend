import SwiftUI
import Charts

struct SpendChartView: View {
    let history: [DailySpend]
    let average: Double

    /// Last 14 days, oldest first
    private var chartData: [DailySpend] {
        let cutoff = Date().addingTimeInterval(-14 * 86400)
        return history
            .filter { $0.date >= cutoff }
            .sorted { $0.date < $1.date }
    }

    var body: some View {
        Chart(chartData) { day in
            BarMark(
                x: .value("Date", day.date, unit: .day),
                y: .value("Cost", day.totalCostUSD)
            )
            .foregroundStyle(barColor(for: day))
            .annotation(position: .overlay) { EmptyView() }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: 7)) { value in
                AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                    .font(.system(size: 9))
            }
        }
        .chartYAxis(.hidden)
        .frame(height: 72)
    }

    private func barColor(for day: DailySpend) -> Color {
        if Calendar.current.isDateInToday(day.date) { return .primary }
        if average > 0 && day.totalCostUSD > average * 2 { return .orange }
        return .secondary
    }
}
