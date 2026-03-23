import SwiftUI
import ServiceManagement

struct SettingsView: View {
    @Environment(AppViewModel.self) private var vm
    @State private var apiKeyInput: String = ""
    @State private var thresholdInput: String = ""
    @State private var isValidating: Bool = false
    @State private var validationError: String?
    @State private var pollSegment: Int = 1  // 0=1min, 1=5min, 2=15min
    @State private var launchAtLogin: Bool = false

    private let pollOptions: [TimeInterval] = [60, 300, 900]
    private let pollLabels = ["1 min", "5 min", "15 min"]

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Title
            Text("ClaudeSpend Settings")
                .font(.headline)

            // API Key
            VStack(alignment: .leading, spacing: 6) {
                Text("Admin API Key")
                    .font(.system(size: 12, weight: .medium))
                SecureField("sk-ant-admin...", text: $apiKeyInput)
                    .textFieldStyle(.roundedBorder)
                Text("Requires an Admin API key from console.anthropic.com/settings/admin-keys")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)

                if let error = validationError {
                    Text(error)
                        .font(.system(size: 11))
                        .foregroundStyle(.red)
                }
            }

            // Daily threshold
            VStack(alignment: .leading, spacing: 6) {
                Text("Daily spend alert threshold")
                    .font(.system(size: 12, weight: .medium))
                HStack {
                    Text("$")
                        .foregroundStyle(.secondary)
                    TextField("0.00", text: $thresholdInput)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 100)
                }
                Text("Sends a system notification when today's spend crosses this amount.")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }

            // Poll interval
            VStack(alignment: .leading, spacing: 6) {
                Text("Cost refresh interval")
                    .font(.system(size: 12, weight: .medium))
                Picker("", selection: $pollSegment) {
                    ForEach(pollLabels.indices, id: \.self) { i in
                        Text(pollLabels[i]).tag(i)
                    }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 200)
                Text("Usage data always refreshes every 60s.")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }

            // Launch at login
            Toggle("Launch at login", isOn: $launchAtLogin)
                .font(.system(size: 12))
                .onChange(of: launchAtLogin) { _, newValue in
                    setLaunchAtLogin(newValue)
                }

            Divider()

            // Action buttons
            HStack {
                Button("Open Console") {
                    NSWorkspace.shared.open(URL(string: "https://console.anthropic.com/billing")!)
                }
                .buttonStyle(.borderless)

                Spacer()

                if vm.hasAPIKey {
                    Button("Remove Key", role: .destructive) {
                        vm.deleteAPIKey()
                        apiKeyInput = ""
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(.red)
                }

                Button("Cancel") {
                    if vm.hasAPIKey { vm.showSettings = false }
                }
                .buttonStyle(.bordered)
                .disabled(!vm.hasAPIKey)

                Button(isValidating ? "Validating…" : "Save") {
                    Task { await save() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(isValidating || apiKeyInput.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(24)
        .frame(width: 400)
        .onAppear(perform: loadCurrentValues)
    }

    // MARK: - Helpers

    private func loadCurrentValues() {
        if let key = try? KeychainService.readAPIKey() {
            apiKeyInput = key
        }
        if vm.dailyThreshold > 0 {
            thresholdInput = String(format: "%.2f", vm.dailyThreshold)
        }
        pollSegment = pollOptions.firstIndex(of: vm.costPollInterval) ?? 1
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    private func save() async {
        validationError = nil
        let key = apiKeyInput.trimmingCharacters(in: .whitespaces)
        guard !key.isEmpty else { return }

        isValidating = true
        defer { isValidating = false }

        do {
            try await vm.saveAPIKey(key)
        } catch AnthropicError.invalidAPIKey {
            validationError = "Invalid key — must start with sk-ant-admin..."
            return
        } catch {
            validationError = error.localizedDescription
            return
        }

        // Save threshold
        vm.dailyThreshold = Double(thresholdInput.replacingOccurrences(of: "$", with: "")) ?? 0

        // Save poll interval
        vm.costPollInterval = pollOptions[pollSegment]
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            print("Launch at login error: \(error)")
        }
    }
}
