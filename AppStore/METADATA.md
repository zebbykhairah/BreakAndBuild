# App Store listing — Break & Build

Fill these into App Store Connect (or a fastlane `deliver` metadata folder). Character
limits noted; current values are within limit.

## Identity

- **App name** (≤30): `Break & Build`
- **Subtitle** (≤30): `Break bad habits, build good`
- **Bundle ID**: `com.zebbykhairah.BreakAndBuild`
- **Primary category**: Health & Fitness
- **Secondary category**: Productivity
- **Age rating**: 4+ (no objectionable content)

## Keywords (≤100 chars, comma-separated, no spaces)

```
days since,quit,habit tracker,streak,sober,sobriety,counter,check in,routine,goal,discipline,break
```

## Promotional text (≤170, editable anytime without review)

```
The habit tracker that doesn't punish you for being human. Break bad habits, build good ones — and keep every win, even when you slip.
```

## Description (≤4000)

```
Break & Build is a habit tracker built around one idea: progress over perfection.

Quitting sugar? Building a reading habit? Break & Build tracks both — and unlike
every other streak app, it's designed for the moment you slip. Reset in one tap,
learn from it, and keep everything you've earned.

TWO KINDS OF CHANGE
• Break a habit — watch the days since your last slip climb: sugar, doomscrolling,
  smoking, impulse buying, whatever you're leaving behind.
• Build a habit — check in each day you show up and grow a streak: workouts, reading,
  cycling, meditation. Set a goal like "4 days a week" so rest days never break it.

THE SLIP ISN'T THE END
Other apps smash your streak to zero and make you feel like a failure. Break & Build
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
Everything else in Break & Build is free.

PRIVATE BY DESIGN
No account. No sign-up. No analytics. Everything stays on your iPhone — or in your
own private iCloud if you turn on sync.

Break the bad. Build the good. One day at a time.

Terms of Use: https://www.apple.com/legal/internet-services/itunes/dev/stdeula/
Privacy Policy: https://zebbykhairah.github.io/BreakAndBuild/privacy.html
```

## What's New (v1.0)

```
The first release of Break & Build:
• Break trackers (days since) and Build trackers (daily check-in streaks)
• One-tap, judgment-free resets that keep your progress
• Slip-pattern insights, milestones, and optional gentle reminders
• Home-screen and lock-screen widgets, with one-tap check-ins
• The Momentum: Your Why, urge support, private reflections, and a trophy shelf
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
- Attach all three to the 1.0 version ("In-App Purchases and Subscriptions") before submitting.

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

## Screenshots

Framed 6.9" marketing images are generated into `AppStore/screenshots/` by
`AppStore/make_screenshots.swift` (see that file). 6.9" (1320×2868) is the required
size; the same images downscale cleanly for the 6.5" slot if you add one.
```
