# In-app event — "New Year, New Streak" (January 2027)

Create in App Store Connect ▸ your app ▸ **In-App Events** ▸ **+**, then **Submit for Review**.
Pair it with the featuring nomination in `FEATURING.md`.

The event is a challenge built on a free feature: start a tracker on 1 January and the app's
1-month milestone celebration fires on 31 January. It deliberately doesn't promise a *trophy*,
because the Trophy Shelf is part of The Momentum (paid); the milestone celebration is free.

## Event details

| Field | Value | Limit |
|---|---|---|
| Reference name | `New Year 2027 challenge` | 64 |
| Event name | `New Year, New Streak` | 30 (20 used) |
| Short description | `Start Jan 1. Reach one month by Jan 31.` | 50 (39 used) |
| Long description | `Pick a habit to break or build on Jan 1. Show up daily and hit your 1-month milestone by the 31st. Slips welcome.` | 120 (113 used) |
| Event badge | **Challenge** | |
| Event deep link | leave empty (the app has no URL scheme; tapping opens the app) | |
| Purpose | **Appropriate for all users** | |
| Priority | **High** | |
| In-app purchase required | **No** (the challenge works without The Momentum) | |
| Countries or regions | All | |

## Dates

| | Date |
|---|---|
| Event start | 1 January 2027, 12:00 AM (local time) |
| Event end | 31 January 2027, 11:59 PM (local time) — the maximum length is 31 days |
| Publish (promotion) start | 18 December 2026 — events can be promoted up to 14 days before they start |

Submit by **mid-December** so review (usually 1–2 days) finishes before the publish date.

## Media

No text in the images: the App Store overlays the event name and short description on the lower
part of the media. Opaque PNGs, regenerated with `swift AppStore/make_event.swift`.

- **Event card** (16:9): `AppStore/event/event_card_1920x1080.png`
- **Event details page** (9:16): `AppStore/event/event_details_1080x1920.png`

When uploading, App Store Connect shows a preview with its text overlay; check that the
overlay only covers the lower part of the phones.
