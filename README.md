# Break & Build

A habit tracker that doesn't punish you for being human.

Break & Build tracks two kinds of change: habits you're **breaking** (days since you quit sugar, doomscrolling, smoking) and habits you're **building** (your streak of workouts, reading, cycling). Both run on the same engine — the difference from every other streak app is that **it's designed around the break**. When you slip or miss a day, resetting takes one tap, captures *why* it happened, and then shows you what survived — your longest run/streak, your reset history, and whether your gaps are growing. Progress over perfection.

## Modes

Every tracker is either a **Break** (break a habit) or a **Build** (build a habit), chosen when you create it. In code this is `TrackerMode.break` / `.build` on the `Tracker` model. The home screen splits them into two sections: **Breakin' Bad** and **Buildin' Good**. All wording flips to match the mode — a *slip* vs a *missed day*, a *run* vs a *streak*, "days since sugar" vs "days of reading." Mode-dependent copy lives in one place: `Shared/ModeCopy.swift`.

**Break trackers** are pure time-since counters: the clock runs until you log a slip.

**Build trackers** run on **daily check-ins**: tap the circle on the home card (or the button on the detail screen) when you show up; tap again to undo. Each tracker has a **weekly target** — "Every day" counts consecutive checked days, while "N days a week" counts consecutive weeks that hit N check-ins, so rest days never break the streak. The current week stays alive as long as the target is still reachable. All streak math is derived purely from check-in history in `Shared/StreakEngine.swift` (current chain, longest, restarts, average, completed segments for the trend bars); logging a "miss" is an annotation that feeds the story and insights, not the counter. Backdating a new build tracker credits check-ins from the start date through yesterday.

## Product principles

1. **The reset is the hero flow.** Slipping must feel like logging data, never like failure. The moment after a reset shows what the slip *couldn't* take away.
2. **Metrics survive resets.** Longest run, total resets, and average gap between slips all persist. A growing average is a win even with an imperfect streak.
3. **Warm, not clinical.** This is for people quitting sugar and building a reading habit, not just capital-A addictions. The copy never shames.
4. **Private by default.** Everything stays on device in SwiftData. No account, no analytics, no backend.

## Tech

- SwiftUI + SwiftData, iOS 17.0+, no dependencies
- Xcode 16 or newer (project uses file-system-synchronized groups)

## Build & run

Open `BreakAndBuild.xcodeproj` in Xcode, pick an iPhone simulator, press Run.

Command line:

```sh
xcodebuild -project BreakAndBuild.xcodeproj -scheme BreakAndBuild \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath build build
```

### Debug launch arguments

- `-seedDemoData` — wipes the store and inserts realistic demo trackers, both modes (DEBUG only)
- `-openFirstTracker` — auto-navigates to the first tracker's detail screen (DEBUG only)
- `-openBuildTracker` — auto-navigates to the first build-mode tracker (DEBUG only)

## Widgets

The `BreakAndBuildWidgetExtension` target ships home-screen widgets (small: first counter; medium: up to three counters) and lock-screen widgets (circular and rectangular). Data is shared through the `group.com.zebbykhairah.BreakAndBuild` app group — both the app and the widget read the same SwiftData store, and the app calls `WidgetCenter.reloadAllTimelines()` after every change.

To add one in the simulator or on a device: long-press the home screen → **Edit** → **Add Widget** → search "Break & Build". Lock-screen widgets are added from the lock-screen customizer.

## Insights

Each counter analyzes its own slip history on-device (`SlipInsights`): day/time clustering ("2 of your 3 slips happened on Saturday afternoons"), dominant triggers, and run-length trend. Insights gate behind minimum data (3+ slips, minimum concentration thresholds) and always state their counts — honest self-knowledge, never a horoscope. The strongest pattern also appears in the post-slip afterglow as "Pattern spotted."

## iCloud sync

The store is mirrored to the user's private CloudKit database via SwiftData
(`cloudKitDatabase: .automatic` in `BreakAndBuildApp.makeContainer()`), with a graceful
fallback to a local-only store when iCloud isn't available. The model is CloudKit-compatible
by construction (defaults on every attribute, optional to-one relationships with inverses,
no unique constraints). Turning sync on requires a paid Apple Developer account and a few
one-time Xcode/CloudKit steps — see **`ICLOUD_SETUP.md`**.

## Onboarding

A four-page first-run flow (`OnboardingView`) introduces the concept (change as a number), the two modes, the reset-positive philosophy, and the on-device privacy story, then hands off to the empty state. It's gated by `@AppStorage("hasCompletedOnboarding")` and presented as a `fullScreenCover` from `HomeView`. Seeding demo data marks onboarding complete; the `-showOnboarding` debug flag forces it back on for review.

## App Store assets

Everything for submission lives in `AppStore/`:

- `METADATA.md` — name, subtitle, keywords, promotional text, full description, what's-new, categories, and privacy answers (the app collects nothing).
- `make_screenshots.swift` — an AppKit composer that frames raw simulator captures (`AppStore/sources/`) on the brand gradient with captions and writes 6.9" (1320×2868) marketing images to `AppStore/screenshots/`. Regenerate with `swift AppStore/make_screenshots.swift` after refreshing the sources.

## Roadmap

- [x] Lock-screen + home-screen widgets (WidgetKit, app-group shared storage)
- [x] Slip-pattern insights (day/time clusters, triggers, run trend)
- [x] Milestone celebrations + optional gentle reminders
- [x] Two modes: Break (quit) and Build (streak), split home sections
- [x] Daily check-ins + frequency-based streaks (e.g. 4×/week) for Build trackers
- [x] First-run onboarding + App Store assets
- [x] iCloud sync via CloudKit (code wired; account setup in `ICLOUD_SETUP.md`)
- [ ] Unit tests for `StreakEngine` (weekly math, DST, locale week-start)
