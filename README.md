# Newyu

_Formerly **Break & Build** (renamed in 2.2). Code, folders, targets and identifiers keep the `BreakAndBuild` name — the bundle ID, app group, iCloud container and product IDs can't change without breaking existing installs._

A habit tracker that doesn't punish you for being human.

Newyu tracks two kinds of change: habits you're **breaking** (days since you quit sugar, doomscrolling, smoking) and habits you're **building** (your streak of workouts, reading, cycling). Both run on the same engine — the difference from every other streak app is that **it's designed around the break**. When you slip or miss a day, resetting takes one tap, captures *why* it happened, and then shows you what survived — your longest run/streak, your reset history, and whether your gaps are growing. Progress over perfection.

## Modes

Every tracker is either a **Break** (break a habit) or a **Build** (build a habit), chosen when you create it. In code this is `TrackerMode.break` / `.build` on the `Tracker` model. The home screen splits them into two sections: **Breakin' Bad** and **Buildin' Good**. All wording flips to match the mode — a *slip* vs a *missed day*, a *run* vs a *streak*, "days since sugar" vs "days of reading." Mode-dependent copy lives in one place: `Shared/ModeCopy.swift`.

**Break trackers** are pure time-since counters: the clock runs until you log a slip. They also get a daily **"Still standing today"** win tap (a `CheckIn` that's purely a positive daily ritual — it does *not* touch the days-since count) so a passive counter has a reason to open every day. An opt-in **8 pm "daily win" reminder** (`ReminderScheduler`, toggle in `RemindersSettingsView`) nudges it.

**Build trackers** run on **daily check-ins**: tap the circle on the home card (or the button on the detail screen) when you show up; tap again to undo. Each tracker has a **weekly target** — "Every day" counts consecutive checked days, while "N days a week" counts consecutive weeks that hit N check-ins, so rest days never break the streak. The current week stays alive as long as the target is still reachable. All streak math is derived purely from check-in history in `Shared/StreakEngine.swift` (current chain, longest, restarts, average, completed segments for the trend bars); logging a "miss" is an annotation that feeds the story and insights, not the counter. Backdating a new build tracker credits check-ins from the start date through yesterday.

**Grace tokens** are *earned* streak protection, and deliberately **build-only** (a "free pass" would rationalize a relapse on a break habit — so break trackers never get one). A **daily** build tracker earns one token per 7 check-ins (`Tracker.reconcileGrace`, capped at 3), and when a single missed day breaks an otherwise-live streak (`StreakEngine.recoverableMissDay`), a "Protect my streak" card spends a token to graced-bridge yesterday (`Tracker.gracedDays`, folded into `effectiveCheckedDays`). Weekly targets already forgive rest days, so they don't use grace.

## Product principles

1. **The reset is the hero flow.** Slipping must feel like logging data, never like failure. The moment after a reset shows what the slip *couldn't* take away.
2. **Metrics survive resets.** Longest run, total resets, and average gap between slips all persist. A growing average is a win even with an imperfect streak.
3. **Warm, not clinical.** This is for people quitting sugar and building a reading habit, not just capital-A addictions. The copy never shames.
4. **Private by default.** Everything stays on device in SwiftData. No account, no analytics, no backend.

## Tech

- SwiftUI + SwiftData, iOS 17.0+
- One dependency: [Lottie](https://github.com/airbnb/lottie-ios) (Swift Package, 4.6.x) for the trophy badge animations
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

Home-screen widgets are **interactive** for build trackers: the check-in circle is a real button (`Button(intent:)` + `ToggleCheckInIntent` in `Shared/CheckInIntent.swift`) that logs or undoes today's check-in directly from the home screen — no app launch. The intent addresses the tracker by its encoded `PersistentIdentifier`, writes to the shared store (`Shared/SharedStore.swift`), and reloads timelines. Lock-screen families stay read-only (iOS doesn't support interactive accessories).

Widgets are also **configurable**: long-press → **Edit Widget** → pick which tracker leads (`SelectTrackerIntent` + `TrackerEntity` in `Shared/TrackerEntity.swift`, via `AppIntentConfiguration`). The chosen tracker fills the small and lock-screen families and goes first on the medium; with no choice, sort order applies.

To add one in the simulator or on a device: long-press the home screen → **Edit** → **Add Widget** → search "Newyu". Lock-screen widgets are added from the lock-screen customizer.

## Insights

Each counter analyzes its own slip history on-device (`SlipInsights`): day/time clustering ("2 of your 3 slips happened on Saturday afternoons"), dominant triggers, and run-length trend. Insights gate behind minimum data (3+ slips, minimum concentration thresholds) and always state their counts — honest self-knowledge, never a horoscope. The strongest pattern also appears in the post-slip afterglow as "Pattern spotted."

## iCloud sync

The store is mirrored to the user's private CloudKit database via SwiftData
(`cloudKitDatabase: .automatic` in `BreakAndBuildApp.makeContainer()`), with a graceful
fallback to a local-only store when iCloud isn't available. The model is CloudKit-compatible
by construction (defaults on every attribute, every relationship optional with an inverse — to-many ones are `[T]?`, read via `allSlips` / `allCheckIns`,
no unique constraints). Turning sync on requires a paid Apple Developer account and a few
one-time Xcode/CloudKit steps — see **`ICLOUD_SETUP.md`**.

## The Momentum (paid tier)

"The Momentum" is the paid tier — positioned as a coach that helps you *change*, not a
capacity unlock. It's gated by the `Momentum` entitlement (`Support/Momentum.swift`,
UserDefaults-backed with a StoreKit seam), presented via `MomentumPaywallView`. Three pillars:

- **Your Why** — `Tracker.whyText`, captured in the add flow and editable on the detail
  screen; resurfaced inside the urge flow at the moment of temptation.
- **Ride It Out** — `UrgeSupportView`, an in-the-moment flow (breathe → remember your why →
  what's at stake → ride it out / log honestly). Riding it out increments `Tracker.urgesRidden`.
- **Momentum Reflections** — `InsightCoach` generates a warm, personal reflection from the
  tracker's data. It uses Apple's **on-device Foundation Models** (`import FoundationModels`,
  guarded by `#available(iOS 26)` + availability check) when Apple Intelligence is present —
  nothing leaves the device — and falls back to a locally composed reflection otherwise.
- **Trophy Shelf** — every milestone on the ladder (1 day → 1 year) has an animated Lottie badge
  (`BreakAndBuild/Assets/d<days>-a-badge.json`, played by `BadgeAnimationView`). The shelf on the
  detail screen shows all nine slots: earned badges animate and open a detail sheet on tap; the
  rest are locked, with the next one highlighted. Earned is driven by `Tracker.bestMilestoneDays`,
  the highest milestone *ever* reached — unlike `lastCelebratedMilestoneDays` it's never reset by a
  slip, so a slip restarts the counter but never empties the shelf. Without The Momentum the shelf
  is a teaser card (with your earned count) that opens the paywall. Under Reduce Motion badges hold
  a still frame; a milestone with no animation file falls back to an SF Symbol trophy.

**Billing (StoreKit 2):** `Momentum` is a real StoreKit 2 store — it loads `Product`s,
`purchase()` verifies the transaction and finishes it, `restore()` calls `AppStore.sync()`,
and `isUnlocked` is derived from verified `Transaction.currentEntitlements` and kept live by a
`Transaction.updates` listener (cached in UserDefaults so gated UI doesn't flash). The paywall
shows live localized prices, falling back to static ones when products aren't loaded.

`Momentum.storekit` (repo root) is a local StoreKit configuration — lifetime (non-consumable) +
a "The Momentum" subscription group with yearly (7-day free trial) and monthly — referenced by
the scheme so **purchases are testable in the simulator when you run from Xcode** (Run ▸ Options ▸
StoreKit Configuration = `Momentum.storekit`; select it there if Xcode doesn't pick it up
automatically). For production, create these three product IDs in App Store Connect — the code
is unchanged. DEBUG launch args: `-momentumUnlocked` / `-momentumLocked`, and
`-showPaywall` / `-showUrge` / `-showReflection`.

## Update banner

iOS installs automatic updates on its own schedule (or never, if the user turned them off), so
`UpdateChecker` asks Apple's public lookup (`itunes.apple.com/lookup?id=6800616062`) for the
latest App Store version, at most every 12 hours, and `HomeView` shows `UpdateBanner` at the
bottom when it's newer than the running version. Dismissing hides that version; the next one
shows again. It skips versions the device's iOS can't install. DEBUG: `-showUpdateBanner`.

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
- [x] "The Momentum" paid tier: Your Why, urge-support flow, on-device AI reflections
- [x] Trophy shelf: permanent `bestMilestoneDays`, animated Lottie badges for all nine milestones, Momentum-gated
- [x] StoreKit 2 billing wired (local `Momentum.storekit` for simulator testing)
- [ ] Create the three Momentum product IDs in App Store Connect (for production)
- [x] Release prep: paywall legal links + renewal disclosure, trial eligibility, restore feedback,
      privacy manifest, `aps-environment`, store listing (`AppStore/METADATA.md`), site updates
- [ ] Unit tests for `StreakEngine` (weekly math, DST, locale week-start)
