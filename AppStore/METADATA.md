# App Store listing — Newyu (formerly Break & Build)

Fill these into App Store Connect (or a fastlane `deliver` metadata folder). Character
limits noted; current values are within limit.

## Identity

- **App name** (≤30): `Newyu` (renamed from Break & Build in 2.2; the old name stays in the
  historical release notes below)
- **Subtitle** (≤30): `Break bad habits, build good`
- **Bundle ID**: `com.zebbykhairah.BreakAndBuild`
- **Primary category**: Health & Fitness
- **Secondary category**: Productivity
- **Age rating**: 4+ (no objectionable content)

## Keywords (≤100 chars per localization, comma-separated, no spaces)

Apple already indexes every word of the name and subtitle (*break, build, bad, habits, good*)
and combines words across fields (*habits* + *tracker* matches "habit tracker"), so the lists
never repeat them. Keywords can only change with a new version.

| Localization | Shown in | Keywords | Chars |
|---|---|---|---|
| English (U.S.) | US and most other stores | `tracker,streak,quit,sober,sobriety,days since,counter,sugar,smoking,vape,alcohol,screen time` | 92 |
| English (U.K.) | United Kingdom | `tracker,streak,quit,stop smoking,vaping,sober,dry january,alcohol free,sugar,days since,counter` | 95 |
| English (Australia) | Australia | `tracker,streak,quit,sober,dry july,vape,smoking,alcohol,sugar,days since,counter,screen time,goal` | 97 |

Until 2.0 the (only) list was
`days since,quit,habit tracker,streak,sober,sobriety,counter,check in,routine,goal,discipline,break`
— it repeated *habit* and *break* from the name/subtitle.

## Localizations (added in 2.1)

Add **English (U.K.)** and **English (Australia)** in App Store Connect: the language menu at
the top right of the version page ▸ **Add localization**. Each one needs its own copy of:

- **Name**: `Newyu` · **Subtitle**: `Break bad habits, build good`
- **Description**: the same text as below — it must keep the Terms of Use line (App Review
  checks every localization)
- **Keywords**: that localization's row in the table above
- **Promotional text**: same as U.S.
- **Support / Marketing URLs**: same as U.S.
- **What's New**: same as U.S.
- **Screenshots**: optional — without their own, they use the U.S. screenshots

## Promotional text (≤170, editable anytime without review)

```
The habit tracker that doesn't punish you for being human. Break bad habits, build good ones — and keep every win, even when you slip.
```

## Description (≤4000)

```
Newyu is a habit tracker built around one idea: progress over perfection.

Quitting sugar? Building a reading habit? Newyu tracks both — and unlike
every other streak app, it's designed for the moment you slip. Reset in one tap,
learn from it, and keep everything you've earned.

TWO KINDS OF CHANGE
• Break a habit — watch the days since your last slip climb: sugar, doomscrolling,
  smoking, impulse buying, whatever you're leaving behind.
• Build a habit — check in each day you show up and grow a streak: workouts, reading,
  cycling, meditation. Set a goal like "4 days a week" so rest days never break it.

THE SLIP ISN'T THE END
Other apps smash your streak to zero and make you feel like a failure. Newyu
does the opposite. When you slip, you log it in five seconds, the clock restarts —
and your longest run, your history, and your average all stay on the board. A reset
is data, not defeat.

SEE THE PATTERN
Every slip you log quietly builds a picture: the day and time you're most at risk,
the trigger behind it, whether your gaps are growing. Gentle, optional nudges can back
you up right before a window where you've slipped before.

MILESTONES WORTH KEEPING
Celebrate the moments that matter — day one, a week, a month, a year — with a calm
little moment, not a confetti cannon.

ALWAYS IN SIGHT
Home-screen and lock-screen widgets keep your counters and streaks a glance away.
Check in to a build habit right from the home screen.

THE MOMENTUM (OPTIONAL UPGRADE)
A coach for the hard moments:
• Your Why — write down the reason you started, and see it when the urge hits.
• Ride It Out — in-the-moment support when a craving strikes: breathe, remember,
  and let it pass.
• Momentum Reflections — a personal read on your patterns, generated privately on
  your device (enhanced with Apple Intelligence on supported devices).
• Trophy Shelf — an animated trophy for every milestone, kept forever. A slip never
  takes one back.
Available yearly (with a 7-day free trial), monthly, or as a one-time lifetime purchase.
Everything else in Newyu is free.

PRIVATE BY DESIGN
No account. No sign-up. No analytics. Everything stays on your iPhone — or in your
own private iCloud if you turn on sync.

Break the bad. Build the good. One day at a time.

Terms of Use: https://www.apple.com/legal/internet-services/itunes/dev/stdeula/
Privacy Policy: https://zebbykhairah.github.io/BreakAndBuild/privacy.html
```

## What's New (v2.2)

```
Break & Build is now Newyu. Same app, same streaks, same trophies: everything you've built is right where you left it. Newyu will now let you know when an update is ready.
```

## What's New (v2.1)

```
Fixes and polish to keep your streaks running smoothly. Enjoying Newyu? After your next milestone, we may ask for a quick rating. Thank you!
```

## What's New (v2.0)

Trim any line that was already in the version currently on the App Store.

```
Break & Build 2.0 — meet The Momentum.

• Trophy Shelf: an animated trophy for every milestone, from day one to a full year.
  A slip restarts the clock — never the shelf.
• Your Why: write down the reason you started, and see it when the urge hits.
• Ride It Out: in-the-moment support when a craving strikes.
• Momentum Reflections: a personal read on your patterns, generated privately on
  your device.
• iCloud sync: your trackers on all your devices, in your own private iCloud.
• Check in to build habits straight from your home-screen widget.

The Momentum is an optional upgrade (yearly with a 7-day free trial, monthly, or
lifetime). Everything you had before stays free.
```

### Version 1.0 notes (for reference)

```
The first release of Break & Build:
• Break trackers (days since) and Build trackers (daily check-in streaks)
• One-tap, judgment-free resets that keep your progress
• Slip-pattern insights, milestones, and optional gentle reminders
• Home-screen and lock-screen widgets
• 100% on-device — no account, no tracking
```

## In-app purchases (create in App Store Connect ▸ Monetization)

Product IDs must match `BreakAndBuild/Support/Momentum.swift` exactly.

| Reference name | Type | Product ID | Price |
|---|---|---|---|
| Momentum Lifetime | Non-Consumable | `com.zebbykhairah.BreakAndBuild.momentum.lifetime` | $49.99 |
| Momentum Yearly | Auto-Renewable, group "The Momentum", 1 year | `com.zebbykhairah.BreakAndBuild.momentum.yearly` | $24.99 + 1-week free intro offer |
| Momentum Monthly | Auto-Renewable, group "The Momentum", 1 month | `com.zebbykhairah.BreakAndBuild.momentum.monthly` | $3.99 |

- Subscription group display name: `The Momentum`. Yearly and Monthly at the **same level**.
- Display names / descriptions: as in `Momentum.storekit` (e.g. "The Momentum — Yearly" /
  "The Momentum, billed yearly. Includes a 7-day free trial.").
- Review screenshot for each: the paywall (tap "Unlock The Momentum" on any tracker).
- Family Sharing: off (can't be turned off once enabled).
- Attach all three to the 2.0 version ("In-App Purchases and Subscriptions") before submitting.

## App Review notes

```
No account or login is needed — the app works fully offline and stores data on device.

To see the paid tier ("The Momentum"): create any tracker, open it, and tap
"Unlock The Momentum" (or the Trophy shelf card). The paywall shows the yearly (7-day
free trial), monthly, and lifetime options, Restore purchase, and Terms / Privacy links.

Momentum Reflections use Apple's on-device Foundation Models when Apple Intelligence is
available (iOS 26+); on other devices the app writes the reflection itself, on device.
No data leaves the device in either case.

Trophies are earned at day milestones (1, 3, 7 … 365 days). To see earned trophies
without waiting, create a tracker and set its start date ("Last time it happened" /
"When did you start?") a few weeks in the past.
```

## App privacy (App Store Connect answers)

- **Data collection**: None. The app collects no data; all content is stored locally
  on device (SwiftData) and, if the user enables iCloud, in their own private CloudKit
  database, which the developer can't access. Purchases are processed by Apple. Answer
  "Data Not Collected."
- **Privacy manifest**: `BreakAndBuild/PrivacyInfo.xcprivacy` (no tracking, no collected
  data; UserDefaults accessed for the app's own settings — reason CA92.1). Lottie ships its own.

## URLs (hosted on GitHub Pages from `docs/`)

- Support URL: `https://zebbykhairah.github.io/BreakAndBuild/`
- Marketing URL (optional): `https://zebbykhairah.github.io/BreakAndBuild/`
- Privacy Policy URL: `https://zebbykhairah.github.io/BreakAndBuild/privacy.html`
- License agreement: Apple's Standard EULA (leave the default in App Store Connect); the
  paywall and description link to it.

## Other App Store Connect fields

- **Copyright**: `2026 Zebby Khairah` (or your business name)
- **Price**: Free (with in-app purchases)
- **Age rating**: answer "None" to every content question → 4+. The app has no
  user-to-user content, web access, or medical claims.
- **Encryption**: `ITSAppUsesNonExemptEncryption = NO` is already in `Info.plist`, so
  no export-compliance question per build.

## Header and search-results artwork (landscape slots)

Not screenshots: these slots only take landscape art. Opaque PNGs, regenerated with
`swift AppStore/make_header.swift` from the same `AppStore/sources/` captures.

- **Header** (accepts 5244×2950, 3840×1646): `AppStore/header/` — icon, tagline and
  subline on the left; trophy shelf in front, home and Sugar behind.
- **Search results** (accepts 5244×2950, 3840×2560, 1920×1280): `AppStore/search/` — icon
  and tagline only (reads at small sizes); home screen in front, trophies and Workout behind.

## Screenshots

Six framed 6.9" (1320×2868) images in `AppStore/screenshots/`, in upload order — the
first three are what shows in App Store search results:

1. `01_home` — Break the bad. / Build the good.
2. `02_trophies` — Every milestone. / Kept forever.
3. `03_break` — Slipped? / You don't start from zero.
4. `04_build` — Show up your way. / Watch streaks grow.
5. `05_urge` — Cravings pass. / Ride it out.
6. `06_reflect` — Know your patterns. / Privately, on device.

Upload them to the **6.9" Display** slot; App Store Connect scales them for smaller iPhones.
If the media manager asks for **6.5" Display** instead, use `AppStore/screenshots/6.5-inch/`
(1284×2778). For the **6.1" / 6.3" Display** slot, use `AppStore/screenshots/6.3-inch/`
(1206×2622). All files are opaque RGB, since App Store Connect rejects screenshots with alpha.

### Regenerating

Raw captures live in `AppStore/sources/` (iPhone 17 Pro simulator, 1206×2622). Use a
dedicated simulator, since `-seedDemoData` wipes the app's data:

```sh
S=$(xcrun simctl create "BB Screenshots" "iPhone 17 Pro"); xcrun simctl boot $S
xcrun simctl status_bar $S override --time 9:41 --batteryState discharging --batteryLevel 100 \
  --dataNetwork wifi --wifiBars 3 --cellularMode active --cellularBars 4
# install a Debug build, then launch with these args and `xcrun simctl io $S screenshot …`:
#   home      -seedDemoData -screenshotMode
#   trophies  -openFirstTracker -scrollToTrophies -momentumUnlocked -screenshotMode
#   break     -openFirstTracker -momentumUnlocked -screenshotMode
#   build     -openBuildTracker -momentumUnlocked -screenshotMode
#   urge      -openFirstTracker -momentumUnlocked -showUrge -screenshotMode  (catch "Breathe in")
#   reflect   -openFirstTracker -momentumUnlocked -showReflection -screenshotMode
swift AppStore/make_screenshots.swift
```
