# iCloud sync (CloudKit) — setup

The code is wired for CloudKit sync. What's done in the repo, and what only you can
do (it needs your Apple Developer account), are separated below.

## What's already wired (in the repo)

- **SwiftData → CloudKit mirroring.** The app's `ModelContainer` uses
  `ModelConfiguration(groupContainer: .identifier(AppGroup.id), cloudKitDatabase: .automatic)`
  (`BreakAndBuildApp.makeContainer()`). The widget reads the same store the same way.
- **Graceful fallback.** If CloudKit can't be brought up (no iCloud account, capability
  not enabled, no paid membership), the app falls back to a **local-only** store and runs
  normally — data just doesn't sync. So nothing breaks before setup is finished.
- **Entitlements.** Both targets declare the iCloud container
  `iCloud.com.zebbykhairah.BreakAndBuild`, the `CloudKit` service, and the existing app
  group, in `BreakAndBuild/BreakAndBuild.entitlements` and
  `BreakAndBuildWidget/BreakAndBuildWidget.entitlements`.
- **CloudKit-compatible model.** Every attribute has a default value, every to-one
  relationship is optional (`Slip.tracker`, `CheckIn.tracker`), every relationship has an
  inverse, and there are **no** `@Attribute(.unique)` constraints — all required by
  CloudKit. Don't add unique constraints or non-optional relationships without revisiting this.

## What you must do (needs your Apple Developer account)

> ⚠️ **CloudKit requires a paid Apple Developer Program membership ($99/yr).** A free
> personal team can build and run the app (local-only), but cannot create an iCloud
> container or enable the iCloud capability.

1. **Set the signing team.** Xcode → target **BreakAndBuild** → *Signing & Capabilities*
   → select your Team. Repeat for the **BreakAndBuildWidgetExtension** target.
2. **Enable the iCloud capability.** Same tab → **+ Capability → iCloud** → tick
   **CloudKit** → under Containers, add/keep `iCloud.com.zebbykhairah.BreakAndBuild`.
   Do this for **both** targets so they share the container. (Xcode will reconcile this
   with the entitlements files already in the repo.)
3. **Enable Background Modes → Remote notifications** (both targets). This lets CloudKit
   push changes so the app syncs in the background; Xcode adds the `aps-environment`
   entitlement automatically. (Foreground sync works without it, but you want this.)
4. **Sign in to iCloud** on the device/simulator: Settings → sign in with the same Apple
   ID you'll test with.
5. **Push the full schema to Development.** SwiftData only creates a record type when it
   first saves one, so push the whole model explicitly: in Xcode, Edit Scheme ▸ Run ▸
   Arguments, add and tick `-initCloudKitSchema`, run once (Debug) on a device or simulator
   signed into iCloud, and look for `☁️ CloudKit schema: pushed to Development ✅` in the
   console. Untick the flag afterwards. (It uses a throwaway store; your data is untouched.)
   In the CloudKit Console ▸ Development ▸ Schema ▸ Record Types you should now see
   `CD_Tracker`, `CD_Slip` and `CD_CheckIn`. Re-run it whenever you add a model field.
6. **Verify sync** across two installs signed into the same iCloud account (two devices,
   or a device + a simulator). Changes should propagate within seconds to a minute.
7. **Before shipping:** open the **CloudKit Console** for `iCloud.com.zebbykhairah.BreakAndBuild`
   and **Deploy Schema Changes…** (bottom-left of the Console, in the Development
   environment) to copy it to Production. App Store builds use the Production environment;
   skipping this means release users won't sync.

## Notes & gotchas

- **Existing local data migrates up** the first time sync runs for a signed-in user — it's
  not lost.
- **Schema changes are additive-only** in CloudKit. Once deployed to Production you can add
  fields/types but not rename or delete them, so treat the model as append-only from here.
- **The widget** doesn't drive sync; it only reads the local mirror the app keeps in the
  app group. No extra work needed beyond giving it the capability (step 2).
- If you ever see the app fall back to local-only unexpectedly, check: paid membership
  active, capability enabled on both targets, container name matches exactly, and the test
  account is signed into iCloud.
