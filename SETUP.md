# Hush — Developer Setup

## Prerequisites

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
   - **Family Controls** (main Hush target only)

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

The Xcode project is generated from `project.yml` — don't edit `Hush.xcodeproj` directly. After adding or removing source files, regenerate:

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

## Notes

- The `Hush.xcodeproj` is not tracked in git — always regenerate it from `project.yml`
- `DEVELOPMENT_TEAM` is left empty in `project.yml` — set it in Xcode's Signing UI
- Screen Time features require a physical device. The timer, stats, profiles, and onboarding all work on the Simulator
