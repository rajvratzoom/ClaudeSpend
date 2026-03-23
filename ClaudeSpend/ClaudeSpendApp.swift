import SwiftUI
import SwiftData

@main
struct ClaudeSpendApp: App {
    @State private var viewModel = AppViewModel()

    var body: some Scene {
        MenuBarExtra {
            PopoverView()
                .environment(viewModel)
        } label: {
            MenuBarLabelView()
                .environment(viewModel)
        }
        .menuBarExtraStyle(.window)
        .modelContainer(for: DailySpend.self)
    }
}
