# ClaudeSpend

macOS menu bar app that shows live Anthropic API spend.

## Requirements
- macOS 14.0 Sonoma or later
- Xcode 15+
- An [Anthropic Admin API key](https://console.anthropic.com/settings/admin-keys) (`sk-ant-admin...`)

## Setup

```bash
# Install xcodegen if needed
brew install xcodegen

# Generate the Xcode project
xcodegen generate

# Open in Xcode
open ClaudeSpend.xcodeproj
```

Then **Run** (⌘R) in Xcode. On first launch a settings sheet opens — paste your Admin API key.

## Build for distribution (ad-hoc signed)

```bash
xcodebuild -scheme ClaudeSpend -configuration Release \
  -derivedDataPath build build

codesign --deep --force --sign - \
  build/Build/Products/Release/ClaudeSpend.app
```

## Features (v1)
- Live spend in menu bar — green/amber/red dot tracks daily threshold
- Popover: 4 stat cards, 14-day bar chart, per-model breakdown
- Cost data refreshes every 5 min; usage tokens every 60s
- System notification when daily threshold is crossed
- API key stored securely in macOS Keychain
- SwiftData persistence — chart survives restarts
- Structured for future iOS WidgetKit extension (`Shared/` group)
