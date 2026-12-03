# Apple Ads plan — Newyu

Apple Ads (formerly Apple Search Ads) places the app at the top of App Store search results
(and optionally the Search tab, Today tab and other apps' product pages). You pay per tap
(CPT), set a daily budget, and can pause any time. Start small, measure, then scale what works.

## 0. Set up the account

1. Go to **ads.apple.com** ▸ sign in with the **same Apple Account as App Store Connect**
   (or one invited to your developer team), so the app can be linked.
2. Choose **Apple Ads Advanced** (full keyword control). If you're offered a simpler,
   automated option, skip it: you want control over keywords and bids.
3. Add a payment method and check **Account Settings** for any new-advertiser promotional credit.
4. Country/region for billing: your own; ads can run in other storefronts.

## 1. Campaign structure

Create one campaign per intent, all **Search results** placement, storefronts **United States,
United Kingdom, Australia** to start (the English listings, keywords and promo art all fit).
Splitting campaigns keeps budgets and results separate.

| Campaign | Purpose | Match type | Daily budget to start |
|---|---|---|---|
| **Brand** | People searching for you by name | Exact | $2 |
| **Category** | Generic searches with clear intent | Exact | $8 |
| **Discovery** | Find new search terms you haven't thought of | Broad + **Search Match on** | $5 |

Total to start: **$15/day** (~$450/month). Adjust to your budget; the ratios matter more
than the amounts.

### Brand (exact)

```
newyu
newyu app
new yu
break and build
break & build
```

(The old name stays for a few months: people still search for it after the rename.)

### Category (exact) — one ad group per theme so each can get its own custom product page

| Ad group | Keywords |
|---|---|
| Habit tracking | `habit tracker`, `habit tracker app`, `streak tracker`, `daily habit tracker`, `routine tracker` |
| Quitting | `quit sugar`, `quit smoking app`, `quit vaping`, `days since counter`, `quit tracker` |
| Sobriety | `sobriety tracker`, `sober counter`, `stop drinking app`, `alcohol free days`, `dry january` |

### Discovery (broad + Search Match)

Broad keywords: `habit tracker`, `quit`, `sober`. Turn **Search Match** on (Apple finds
related searches automatically). Every week, check **Search Terms**: move terms that convert
into the Category campaign as exact keywords, and add irrelevant ones as **negative keywords**.

### Negative keywords (all non-brand campaigns)

```
newyu
new yu
break and build
break & build
```

(So brand searches are only paid for in the cheap Brand campaign.) Add more as Search Terms
reveal them, e.g. searches for unrelated "break" or "build" games.

## 2. Bids

- Start each keyword at the **low end of Apple's suggested bid range** shown next to it.
- After ~1 week, look at **cost per install (CPI)** per keyword:
  - Converting well and cheap → raise the bid ~20% to win more impressions.
  - Taps but few installs → the listing isn't convincing for that search; lower the bid or
    give that ad group a better custom product page.
  - No impressions → the bid is too low; raise it in steps.
- Optional: set a **CPA goal** per ad group once you know a sensible cost per install.

## 3. Custom product pages (makes ads convert better)

In App Store Connect ▸ **Custom Product Pages** ▸ **+**, create pages that reorder the
screenshots to match the search, then select them per ad group in Apple Ads:

| Page | Lead screenshot | Use for ad group |
|---|---|---|
| Quit & sober | `03_break` (Slipped? You don't start from zero.) | Quitting, Sobriety |
| Build habits | `04_build` (Show up your way.) | Habit tracking |
| Trophies | `02_trophies` (Every milestone. Kept forever.) | Discovery |

Custom product pages need App Review but no app update.

## 4. Timing

- **Late December – January** is peak season (New Year's resolutions, Dry January in the UK).
  Consider doubling the Category budget from ~26 December to mid-January, alongside the
  "New Year, New Streak" in-app event (`EVENT.md`).
- **Australia: Dry July** — raise the Sobriety ad group's AU budget in late June – July.

## 5. Measuring results (without adding tracking)

The app has no analytics and promises none, so measure from the outside:

- **Apple Ads dashboard**: impressions, taps, installs, CPT and CPI per keyword. Installs are
  attributed by Apple without any code in the app.
- **App Store Connect ▸ Analytics**: downloads and proceeds over time; compare the weeks
  with ads running against the weeks without.
- Subscriptions per keyword would need Apple's AdServices attribution in the app, which goes
  against the "no analytics" promise. Skip it unless you decide otherwise and update the
  privacy policy first.

**Rule of thumb:** if an install costs more than about a third of what an average user pays
you over their first year, that keyword is losing money; pause it or lower the bid.

## Weekly checklist

1. Search Terms report ▸ promote winners to exact, add losers as negatives.
2. Adjust bids by CPI (section 2).
3. Pause keywords with high spend and no installs after ~2 weeks.
4. Keep the total within budget; move money from weak campaigns to strong ones.
