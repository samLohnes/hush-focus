# Hush

A native iOS focus timer with real app blocking. Set a work duration, block distracting apps at the system level, and focus. When time's up, a notification is sent to take a break. Your apps unlock automatically.

Built with SwiftUI, SwiftData, and Apple's Screen Time APIs (FamilyControls, ManagedSettings, DeviceActivity).

## Features

- **Pomodoro-style timer** — customizable work/break/long break cycles
- **Real app blocking** — selected apps are locked at the OS level during focus intervals, not just hidden
- **Custom shield overlay** — branded shield with override option when opening blocked apps
- **Override friction** — 15-second delay + confirmation before unblocking, with override history tracked in stats
- **Multiple profiles** — named timer configurations with independent block lists
- **Session stats** — focus time, completion rate, override frequency with daily charts
- **Dark mode** — adaptive warm color palette

## Requirements

- **Xcode 16+** with iOS 17+ SDK
- **XcodeGen** — install via Homebrew:
  ```
  brew install xcodegen
  ```
- **Physical iOS device** for testing Screen Time features (FamilyControls, shields, and FamilyActivityPicker do not work in the Simulator)
- **Apple Developer Program membership** ($99/year) — required for the FamilyControls entitlement

## Getting Started

1. **Clone the repo:**
   ```
   git clone <repo-url>
   cd hush
   ```

2. **Generate the Xcode project:**
   ```
   xcodegen generate
   ```

3. **Open in Xcode:**
   ```
   open Hush.xcodeproj
   ```

4. **Set your Development Team:**
   - Select each target (Hush, HushDeviceActivity, HushShieldConfig, HushShieldAction)
   - Go to **Signing & Capabilities** → set your team under **Signing**
   - Check **Automatically manage signing**

5. **Add required capabilities** (for each of the 4 targets):
   - **App Groups** → add `group.com.hush-focus.shared`
   - **Family Controls** (all 4 targets)

6. **Build and run** on your physical device (Cmd+R).

## Running Tests

Tests run on the iOS Simulator (no device required):

```
xcodegen generate
xcodebuild -project Hush.xcodeproj -scheme HushTests \
  -destination 'platform=iOS Simulator,name=iPhone 15 Pro' test
```

Or use **Cmd+U** in Xcode with the HushTests scheme selected.

## Project Structure

The Xcode project is generated from `project.yml` don't edit `Hush.xcodeproj` directly. After adding or removing source files, regenerate:

```
xcodegen generate
```

```
Hush/
  App/              Entry point and root ContentView
  Models/           SwiftData models (TimerProfile, FocusSession, etc.)
  Services/         Business logic (TimerEngine, DataManager, SessionCoordinator, etc.)
  UI/
    Atoms/          Smallest UI components (buttons, text, icons)
    Molecules/      Composed components (CircularTimer, ProfileRow, etc.)
    Organisms/      Full screens (TimerView, StatsView, ProfileListView, etc.)
    Theme/          Colors, typography, spacing, haptics
Shared/             Constants shared between app and extensions
HushDeviceActivity/ DeviceActivityMonitor extension
HushShieldConfig/   Shield appearance customization extension
HushShieldAction/   Shield button handler extension
HushTests/          Unit tests
```

## Architecture

- **Atomic Design** — UI components organized as Atoms → Molecules → Organisms
- **SwiftData** — local persistence with shared App Group container for extension access
- **TimerEngine** — testable state machine with `TimeProvider` protocol for mock clock injection
- **SessionCoordinator** — orchestrates timer, blocking, notifications, and data persistence
- **3 App Extensions** — DeviceActivityMonitor (background shield management), ShieldConfigurationDataSource (custom shield UI), ShieldActionDelegate (override button handling)

## Notes

- `Hush.xcodeproj` is not tracked in git — always regenerate from `project.yml`
- `DEVELOPMENT_TEAM` is left empty in `project.yml` — set it in Xcode's Signing UI
- Screen Time features require a physical device
- The timer, stats, profiles, and onboarding all work on the Simulator without Screen Time
