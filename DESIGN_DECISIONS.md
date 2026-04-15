# Design Decisions

Key decisions made during development and the reasoning behind them.

## Architecture

**XcodeGen over manual .xcodeproj**
The Xcode project is generated from `project.yml` rather than tracked directly. This avoids merge conflicts in the massive `.pbxproj` file, keeps the project definition human-readable, and prevents developer-specific signing config (team IDs) from leaking into version control.

**Atomic Design for UI**
UI components follow an Atoms → Molecules → Organisms hierarchy. This gives each screen a clear scope boundary — a developer working on the Stats tab knows to use `StatCard` and `StatCardGrid`, not inline their own card styles. It also means the design system (Theme files) produces concrete atom implementations that all screens consume.

**SwiftData over Core Data**
SwiftData is simpler, integrates natively with SwiftUI's `@Query`, and the app targets iOS 17+ which makes it safe to rely on. No need for the complexity of Core Data's stack.

**Actor-isolated DataManager**
All SwiftData operations go through a `DataManager` actor. This ensures thread safety without manual synchronization. UI views never touch `ModelContext` directly for writes — they go through the coordinator or DataManager.

**Protocol-based services for testability**
`BlockingManaging` protocol on the blocking manager lets us inject mocks in unit tests. The `TimeProvider` protocol on `TimerEngine` allows testing timer logic without real-time waits.

## Timer

**Simple decrement over wall-clock computation for display**
`tick()` decrements `remainingSeconds -= 1` rather than computing from wall-clock every second. Wall-clock diff caused visual artifacts — partial-second offsets made the display skip seconds. The simple decrement gives clean 1-second transitions. Wall-clock is used for periodic drift correction (every 30 ticks) and for background reconciliation.

**No pause functionality**
Sessions can only be started or stopped, not paused. Rationale from the original spec: requiring a tap to resume creates a decision point where the user might bail. Auto-advancing maintains momentum. This also simplifies the state machine considerably.

**Auto-advancing intervals**
Breaks and work intervals start automatically without user interaction. The notification serves as the "heads up" rather than a gate. Users who want to stop can always tap Stop.

## Screen Time / App Blocking

**Three app extensions**
`DeviceActivityMonitor` (background shield management), `ShieldConfigurationDataSource` (custom shield appearance), and `ShieldActionDelegate` (override button handling) are required by Apple's Screen Time API architecture. Each runs in a separate process with strict memory limits.

**Extension point identifiers**
Correct identifiers are: `com.apple.ManagedSettingsUI.shield-configuration-service`, `com.apple.ManagedSettings.shield-action-service`, `com.apple.deviceactivity.monitor`. These are undocumented — we discovered them through trial and error after the documented values (`com.apple.shieldconfiguration`, etc.) caused "missing extension cache entry" errors.

**All four shield config methods required**
`ShieldConfigurationDataSource` requires overriding all four `configuration(shielding:)` methods (application, application+category, webDomain, webDomain+category). Overriding only the first two causes the custom shield to not load — iOS silently falls back to the default shield.

**Family Controls entitlement on all extensions**
All three extensions need `com.apple.developer.family-controls` in their entitlements, not just the main app. Without this, iOS refuses to load the extensions.

**Override via notification bridge**
`ShieldActionDelegate` extensions cannot open URLs or launch the main app directly. When the user taps "Request Override" on the shield, the extension writes a flag to shared UserDefaults and sends a local notification. The user taps the notification to open Hush, then taps "Override Block" on the timer screen. We attempted auto-triggering the override flow on foreground transition but the timing was unreliable.

**Self-shielding warning**
Testing shows iOS prevents an app from shielding itself, but this isn't documented by Apple. We added a warning ("Do not select Hush") in the app picker as a precaution since `FamilyActivityPicker` doesn't allow filtering the app list.

## Do Not Disturb

**Not implemented — intentional**
iOS has no public API for an app to programmatically toggle a user's Focus or DND. The Screen Time shield blocks app access but does not suppress notifications from blocked apps. We evaluated guided Focus setup (asking users to create a "Hush" Focus in Settings) but removed it entirely — including all related code — because the app couldn't activate it automatically, making the setup friction with no payoff. Users who want DND during focus sessions can enable it manually.

## Override Flow

**Navigating away cancels the override**
Originally attempted to auto-restart the override countdown when the user returns after backgrounding. The foreground detection was unreliable — `scenePhase` observers and `handleForegroundTransition()` had timing issues. Simplified to: backgrounding = choosing not to override. The user can always tap "Override Block" again.

**15-second delay shows 0 before transitioning**
The countdown counts all the way to 0 and pauses for 0.5 seconds before showing the confirmation phase. Previously it jumped from 1 directly to the confirmation, which felt abrupt and unsatisfying.

**"Stay Focused" is prominent, "Break Focus" is subtle**
The confirmation phase shows "Stay Focused" as a full primary button and "Break Focus" as a plain text link in coral. The path of least resistance is staying focused — breaking focus requires a deliberate choice of the less-prominent option.

**Override info is transparent**
The confirmation tells the user exactly what will happen: "Apps will unblock for this interval. Blocking resumes on your next work period." No guilt, no vague consequences — just facts.

## Onboarding

**Single swipeable flow**
Onboarding is one continuous `TabView` with 6 pages (4 tutorial + Screen Time permission + app selection), not a multi-phase flow with different UI paradigms. The consistent swipe interaction and progressive background tint create a sense of forward motion.

**App selection during onboarding**
Users can select apps to block immediately after granting Screen Time permission, while the concept is fresh. These are applied to the default "Classic" profile. Skippable — the Classic profile works without blocked apps.

**Notification permission during onboarding completion**
Requested at the end of onboarding (not during a permission-specific step) to avoid permission fatigue. The dialog appears after the user is already committed to using the app.

## UI

**GeometryReader for timer positioning**
The timer ring is pinned at 40% from the top of the screen using `GeometryReader` + `.position()`. This ensures the timer stays in the same position regardless of what's in the top section (profile selector in idle, profile name in active) or bottom section (start button vs. stop/override). Previous approaches using `Spacer()` caused the timer to shift when the bottom content changed height.

**IntervalQueue replaces text summary**
The static "25 min work → 5 min break → ×4 → 15 min long break" text was replaced with a scrollable horizontal queue of interval cards. The current interval is highlighted, completed intervals are grayed out, and the queue auto-scrolls to keep the active card centered.

**Custom DurationPicker with tappable numpad**
Steppers are bad for large value changes (tapping +1 fifty times). The `DurationPicker` has custom +/- circle buttons for small adjustments and a tappable value that opens the numpad for typing exact values. The +/- buttons stay visible during numpad editing.

**SF Pro Rounded throughout**
All typography uses `.rounded` design variant for a warmer, friendlier feel that matches the calming aesthetic. Previously only buttons and timer digits used rounded — body text and captions used default SF Pro which felt inconsistent.

**Adaptive dark mode colors**
All colors are defined as adaptive `UIColor` with explicit light and dark variants. Dark mode uses warm charcoal (not pure black), muted accent brightening, and warm shadows. No cool grays or harsh contrasts.

**Tab bar tint**
The tab bar uses sage green for the selected tab and muted gray for unselected, matching the app's palette. Configured in `HushApp.init()` before any views are created to ensure the appearance takes effect immediately.

**Profile picker as bottom sheet**
The profile selector on the timer screen was changed from a `.popover` (which renders as an awkward system sheet on iPhone) to a custom bottom sheet with our design system styling, radio-style selection, and cycle summary per profile.

**Stop confirmation as custom sheet**
Replaced the system `.confirmationDialog` (which had text truncation issues on smaller screens) with a custom bottom sheet using `HushButton` variants. "Keep Going" is primary (prominent), "End Session" is destructive.
