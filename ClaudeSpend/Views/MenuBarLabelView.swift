import SwiftUI

struct MenuBarLabelView: View {
    @Environment(AppViewModel.self) private var vm

    private var dot: Color {
        guard vm.dailyThreshold > 0 else { return .green }
        let ratio = vm.summary.todayCostUSD / vm.dailyThreshold
        if ratio >= 0.9 { return .red }
        if ratio >= 0.7 { return .orange }
        return .green
    }

    var body: some View {
        HStack(spacing: 3) {
            Circle()
                .fill(dot)
                .frame(width: 6, height: 6)
            Text(vm.summary.todayCostUSD.formatted(.currency(code: "USD").precision(.fractionLength(2))))
                .font(.system(size: 12, weight: .medium, design: .monospaced))
        }
        .padding(.horizontal, 4)
    }
}
