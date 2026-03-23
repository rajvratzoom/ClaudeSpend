import SwiftUI
import SwiftData

struct PopoverView: View {
    @Environment(AppViewModel.self) private var vm
    @Environment(\.modelContext) private var modelContext
    @State private var relativeTime: String = ""
    private let relativeFormatter = RelativeDateTimeFormatter()

    var body: some View {
        VStack(spacing: 0) {
            // MARK: Header
            HStack {
                Text("API spend")
                    .font(.system(size: 13, weight: .medium))
                Spacer()
                Group {
                    if vm.summary.isOffline {
                        Label("Offline", systemImage: "wifi.slash")
                    } else if vm.summary.isRateLimited {
                        Label("Rate limited", systemImage: "clock.badge.exclamationmark")
                    } else if let date = vm.summary.lastUpdated {
                        Text("Updated \(relativeFormatter.localizedString(for: date, relativeTo: .now))")
                            .onReceive(Timer.publish(every: 30, on: .main, in: .common).autoconnect()) { _ in
                                relativeTime = relativeFormatter.localizedString(for: date, relativeTo: .now)
                            }
                    } else {
                        Text("Fetching…")
                    }
                }
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)
            .padding(.bottom, 8)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    // MARK: Stat cards
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        StatCard(label: "Today", value: vm.summary.todayCostUSD)
                        StatCard(label: "This month", value: vm.summary.monthCostUSD)
                        StatCard(label: "7-day avg/day", value: vm.summary.weekDailyAverage)
                        StatCard(label: "Month forecast", value: vm.summary.monthEndForecast)
                    }

                    // MARK: 14-day chart
                    SpendChartView(
                        history: vm.dailyHistory,
                        average: vm.summary.weekDailyAverage
                    )

                    // MARK: Model breakdown
                    ModelBreakdownView(shares: vm.modelShares)
                }
                .padding(14)
            }

            Divider()

            // MARK: Footer
            HStack {
                Button("Settings") {
                    vm.showSettings = true
                }
                .buttonStyle(.plain)
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)

                Spacer()

                if vm.dailyThreshold > 0 {
                    Text("Alert \(vm.dailyThreshold.formatted(.currency(code: "USD").precision(.fractionLength(0))))/day")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(.secondary.opacity(0.15), in: Capsule())
                }

                Spacer()

                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .buttonStyle(.plain)
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
        }
        .frame(width: 320)
        .onAppear {
            vm.onAppear(modelContext: modelContext)
        }
        .sheet(isPresented: Binding(
            get: { vm.showSettings },
            set: { vm.showSettings = $0 }
        )) {
            SettingsView()
                .environment(vm)
        }
    }
}

// MARK: - Stat Card

private struct StatCard: View {
    let label: String
    let value: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            Text(value.formatted(.currency(code: "USD").precision(.fractionLength(2))))
                .font(.system(size: 18, weight: .medium, design: .monospaced))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
    }
}
