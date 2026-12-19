# Design Spec — Mock Trading App

Text wireframes and UI rules for implementation. Read with [PRD.md](PRD.md); section refs like **F3** point there.

**Visual mockups (Figma-style canvas, clickable):** https://claude.ai/artifact/2B4nBGjnNBbevxp4czeB3W. This file is the source of truth for rules; the canvas shows the look.

**Style:** Material 3, clean and dense, numbers first. Light and dark themes from the same tokens. Phone portrait only.

---

## 1. Design tokens

### Colours (semantic — never hardcode hex in widgets)

| Token | Light | Dark | Use |
|---|---|---|---|
| `seed` | `#3F51B5` | same | Material 3 `ColorScheme.fromSeed` |
| `gain` | `#1B873F` | `#34C759` | Positive change / P&L, BUY |
| `loss` | `#D1242F` | `#FF453A` | Negative change / P&L, SELL |
| `neutral` | `#6B7280` | `#9CA3AF` | Zero change, secondary text |
| `flashUp` | `gain` @ 18% opacity | `gain` @ 24% | Background flash on uptick |
| `flashDown` | `loss` @ 18% opacity | `loss` @ 24% | Background flash on downtick |
| `divider` | `outlineVariant` | `outlineVariant` | Row separators |

### Typography

| Style | Spec | Use |
|---|---|---|
| `symbol` | 15 / w600 | Stock symbol |
| `caption` | 12 / w400 / `neutral` | Company name, labels |
| `price` | 15 / w600 / **tabular figures** | LTP, money values |
| `change` | 12 / w500 / **tabular figures** / gain-loss colour | Change, change % |
| `heroNumber` | 24 / w700 / tabular | Wallet balance, summary P&L |

**Every number uses `FontFeature.tabularFigures()`** and is **right-aligned**, so digits don't jitter as prices change.

### Spacing & sizes
- Spacing scale: 4 · 8 · 12 · 16 · 24.
- Screen horizontal padding: 16.
- Quote row height: **64** (fixed, use `itemExtent` / `prototypeItem` for list performance).
- Holding row height: **88** (fixed).
- Corner radius: 12 (cards, sheets), 8 (chips, inputs).

### Motion
- Price flash: background tint fades from `flashUp`/`flashDown` to transparent over **400 ms**, ease-out. A new tick restarts it.
- Holdings re-sort: rows animate to their new position (~250 ms) when order changes.

### Formatting (see PRD §6)
- `₹1,00,000.00` — Indian grouping, always 2 decimals.
- Signed: `+₹12.50` / `−₹3.05` / `+1.24%` / `−0.40%`; zero shows `0.00` / `0.00%` in `neutral`.
- Use the real minus sign `−` (U+2212), not hyphen.
- Quantities: `1,250` (grouping, no decimals).

---

## 2. Shared components

### `QuoteRow` — used by Market, Watchlist, Stock picker
```
┌──────────────────────────────────────────────────┐
│ RELIANCE                            ₹1,412.60   │  ← symbol            price (flashes)
│ Reliance Industries          +12.40 (+0.89%)    │  ← caption           change (coloured)
└──────────────────────────────────────────────────┘
```
- Left column: symbol / company name. Right column: LTP / change + change %.
- Only the right column listens to price updates; the left column is static (const).
- Flash applies to the LTP cell background (rounded 6, padding 4×2).
- Optional `trailing` slot (drag handle in Watchlist edit mode, checkbox in picker).

### `PriceText`
LTP text bound to one symbol's quote; owns the flash animation. Flash only if price actually changed.

### `ChangeText`
`+12.40 (+0.89%)` coloured by sign. Variant `compact` = only %.

### `EmptyState`
```
            ┌─────────┐
            │  icon   │
            └─────────┘
          Title text (16 w600)
     Short helpful sentence (caption)
          [  Primary action  ]
```

### `SideToggle`
Segmented button `[  BUY  |  SELL  ]`; selected BUY fills `gain`, selected SELL fills `loss`.

### `MoneyText`
Formats paise → `₹x,xx,xxx.xx`, optional sign & colour.

---

## 3. App shell

```
┌──────────────────────────────────────────────────┐
│                 (screen content)                 │
│                                                  │
├────────────┬────────────┬────────────┬───────────┤
│     ☆      │     📈     │     💼     │    👤     │
│ Watchlist  │   Market   │  Holdings  │  Account  │
└────────────┴────────────┴────────────┴───────────┘
```
- `NavigationBar` (M3). Tabs keep state when switching (indexed stack).
- Default tab on launch: **Watchlist**.

---

## 4. Screens

### 4.1 Watchlist (F3)

**Default**
```
┌──────────────────────────────────────────────────┐
│ Watchlist                              ✎   ⋮     │  ← edit mode, manage menu
├──────────────────────────────────────────────────┤
│ [My Watchlist]  Banks   IT        +              │  ← scrollable tabs, + = new list
├──────────────────────────────────────────────────┤
│ RELIANCE                            ₹1,412.60   │
│ Reliance Industries          +12.40 (+0.89%)    │
├──────────────────────────────────────────────────┤
│ TCS                                 ₹3,201.15   │
│ Tata Consultancy Services    −14.65 (−0.46%)    │
├──────────────────────────────────────────────────┤
│ INFY                                ₹1,568.45   │
│ Infosys                         0.00 (0.00%)    │
├──────────────────────────────────────────────────┤
│                    ...                           │
│                                        ┌──────┐  │
│                                        │ + Add│  │  ← FAB: open stock picker
│                                        └──────┘  │
└──────────────────────────────────────────────────┘
```
- Tap row → Order ticket (4.4).
- Swipe row left → red "Remove" background → removes; snackbar "TCS removed · UNDO".

**Edit mode** (tap ✎, shows "Done")
```
├──────────────────────────────────────────────────┤
│ ⊖  RELIANCE                ₹1,412.60       ≡    │  ← ⊖ remove, ≡ drag handle
│    Reliance Industries   +12.40 (+0.89%)        │
├──────────────────────────────────────────────────┤
│ ⊖  TCS                     ₹3,201.15       ≡    │
```
- `ReorderableListView` with drag handles; rows keyed by **symbol**.

**Manage menu (⋮)** → `Rename list` · `Delete list` (disabled with tooltip "Keep at least one watchlist" if only one).

**Create / Rename dialog**
```
┌─────────────────────────────────┐
│ New watchlist                   │
│ ┌─────────────────────────────┐ │
│ │ Banks                       │ │
│ └─────────────────────────────┘ │
│ A list with this name exists    │  ← inline error (loss colour)
│                                 │
│            Cancel     Create    │  ← Create disabled while invalid
└─────────────────────────────────┘
```

**Delete confirm:** "Delete 'Banks'? This removes the list and its 4 stocks." · Cancel / **Delete** (loss colour).

**Empty state**
```
│                 ☆                                │
│          No stocks in Banks                      │
│   Add stocks to track their live prices.        │
│            [ + Add stocks ]                      │
```

### 4.2 Stock picker (bottom sheet)
```
┌──────────────────────────────────────────────────┐
│              ───                                 │
│ Add to "Banks"                         Done      │
├──────────────────────────────────────────────────┤
│ ☑ HDFCBANK                  ₹982.30   Added     │  ← already in list: disabled, muted
│ ☐ ICICIBANK               ₹1,365.25             │
│ ☑ SBIN                      ₹812.70             │  ← newly selected
│ ☐ AXISBANK                ₹1,128.90             │
│ ...all 10 stocks...                              │
├──────────────────────────────────────────────────┤
│           [   Add 1 stock   ]                    │  ← disabled when 0 selected
└──────────────────────────────────────────────────┘
```

### 4.3 Market (F2)
```
┌──────────────────────────────────────────────────┐
│ Market                          ● Live  1/s      │  ← feed status chip (Paused / Stress 10/s)
├──────────────────────────────────────────────────┤
│ AXISBANK                          ₹1,129.35  ▓  │  ← ▓ = flash (green/red bg)
│ Axis Bank                     +0.45 (+0.04%)    │
├──────────────────────────────────────────────────┤
│ BHARTIARTL                        ₹1,948.55     │
│ Bharti Airtel                   0.00 (0.00%)    │
├──────────────────────────────────────────────────┤
│ HDFCBANK                            ₹979.10  ▓  │
│ HDFC Bank                     −3.20 (−0.33%)    │
├──────────────────────────────────────────────────┤
│ ...all 10, alphabetical...                       │
└──────────────────────────────────────────────────┘
```
- Feed status chip: green dot "Live" + rate; grey "Paused" when paused. Tap → Debug settings.
- Tap row → Order ticket.

### 4.4 Order ticket (F4) — full-screen route
**Buy, valid**
```
┌──────────────────────────────────────────────────┐
│ ✕                                                │
│ RELIANCE                                         │
│ Reliance Industries                              │
│ ₹1,412.60  ▓              +12.40 (+0.89%)        │  ← live, flashes
├──────────────────────────────────────────────────┤
│        [   BUY   |   SELL   ]                    │
│                                                  │
│ Quantity                                         │
│ ┌───┬──────────────────────────────────┬───┐    │
│ │ − │               10                 │ + │    │  ← numeric keyboard, steppers
│ └───┴──────────────────────────────────┴───┘    │
│                                                  │
│ Market price                       ₹1,412.60    │
│ Order value (approx.)             ₹14,126.00    │  ← live: qty × LTP
│ Available balance               ₹1,00,000.00    │
│                                                  │
│ Executes at market price at the moment you       │
│ place the order.                                 │  ← caption
├──────────────────────────────────────────────────┤
│ [        BUY 10 RELIANCE         ]               │  ← gain colour, full width
└──────────────────────────────────────────────────┘
```

**Buy, insufficient balance**
```
│ ┌───┬──────────────────────────────────┬───┐    │
│ │ − │               100                │ + │    │  ← input border = loss colour
│ └───┴──────────────────────────────────┴───┘    │
│ Insufficient balance. Need ₹1,41,260.00,         │
│ available ₹1,00,000.00.   Add funds →            │  ← link opens Add funds sheet
│ ...                                              │
│ [        BUY 100 RELIANCE        ]  (disabled)   │
```

**Sell**
```
│        [   BUY   |   SELL   ]   ← SELL selected │
│ Quantity  ...                                    │
│ You only hold 5 shares                           │  ← when qty > held
│                                                  │
│ Market price                       ₹1,412.60    │
│ Order value (approx.)              ₹8,475.60    │
│ Holding                   5 shares @ ₹1,390.00  │  ← or "You don't hold RELIANCE"
│ ...                                              │
│ [        SELL 6 RELIANCE         ]  (disabled)   │  ← loss colour
```
- Submitting: button shows spinner, disabled.
- Price moved at submit → error banner above button: "Price moved to ₹1,415.00 — insufficient balance."
- Keyboard: button stays above keyboard.

### 4.5 Order confirmation
```
┌──────────────────────────────────────────────────┐
│                                                  │
│                   ✓  (gain circle)               │
│               Order executed                     │
│           Bought 10 RELIANCE                     │
│                                                  │
│ ┌──────────────────────────────────────────────┐ │
│ │ Executed price               ₹1,412.60       │ │
│ │ Quantity                            10       │ │
│ │ Order value                 ₹14,126.00       │ │
│ │ Realized P&L                  +₹226.00       │ │  ← Sell only
│ │ Balance after               ₹85,874.00       │ │
│ │ Time                 19 Dec 2026, 10:42:05   │ │
│ └──────────────────────────────────────────────┘ │
│                                                  │
│ [ View holdings ]           [      Done      ]   │
└──────────────────────────────────────────────────┘
```
- "Done" pops back to where the ticket was opened from. "View holdings" switches to Holdings tab.

### 4.6 Holdings (F6)
```
┌──────────────────────────────────────────────────┐
│ Holdings (4)                     Sort: P&L ↓ ▾   │
├──────────────────────────────────────────────────┤
│ ┌──────────────────────────────────────────────┐ │
│ │ Total P&L                                    │ │
│ │ +₹2,345.60   +3.12%                          │ │  ← heroNumber, coloured
│ │                                              │ │
│ │ Invested          Current value              │ │
│ │ ₹75,180.00        ₹77,525.60                 │ │
│ └──────────────────────────────────────────────┘ │
├──────────────────────────────────────────────────┤
│ 10 qty · Avg ₹1,390.00                 +1.63%   │  ← caption           P&L %
│ RELIANCE                             +₹226.00   │  ← symbol            P&L ₹ (price style)
│ Invested ₹13,900.00          LTP ₹1,412.60 ▓    │  ← caption           LTP (flashes)
│                          Cur. ₹14,126.00        │  ← current value
├──────────────────────────────────────────────────┤
│ 5 qty · Avg ₹3,250.00                  −1.04%   │
│ TCS                                  −₹169.25   │
│ Invested ₹16,250.00          LTP ₹3,216.15      │
│                          Cur. ₹16,080.75        │
├──────────────────────────────────────────────────┤
│ ...                                              │
└──────────────────────────────────────────────────┘
```
- Row shows all required fields: symbol, qty, avg cost, LTP, current value, P&L ₹, P&L %.
- Sort menu: `P&L: high to low` (default) · `P&L: low to high` · `Symbol A–Z` · `Current value: high to low`. Current choice shown in header.
- Summary card updates live with rows.
- Tap row → Order ticket.

**Empty state:** 💼 "No holdings yet" · "Stocks you buy will appear here." · `[ Explore market ]` → Market tab.

### 4.7 Account
```
┌──────────────────────────────────────────────────┐
│ Account                                          │
├──────────────────────────────────────────────────┤
│ ┌──────────────────────────────────────────────┐ │
│ │ Available balance                            │ │
│ │ ₹85,874.00                                   │ │  ← heroNumber
│ │                          [ + Add funds ]     │ │
│ └──────────────────────────────────────────────┘ │
│                                                  │
│ 🧾  Order history                         ›     │
│ ⚙   Market feed settings                  ›     │
│                                                  │
│                 v1.0.0 · Mock data               │
└──────────────────────────────────────────────────┘
```

### 4.8 Add funds (bottom sheet, F5)
```
┌──────────────────────────────────────────────────┐
│              ───                                 │
│ Add funds                                        │
│ Current balance ₹85,874.00                       │
│                                                  │
│ ┌──────────────────────────────────────────────┐ │
│ │ ₹ 50,000                                     │ │  ← whole rupees, numeric
│ └──────────────────────────────────────────────┘ │
│ Minimum ₹100                                     │  ← helper / inline error
│                                                  │
│ ( +₹10,000 )  ( +₹50,000 )  ( +₹1,00,000 )       │  ← chips add to field value
│                                                  │
│ [         Add ₹50,000          ]                 │
└──────────────────────────────────────────────────┘
```
Errors: "Enter an amount" · "Minimum ₹100" · "Maximum ₹10,00,000 per deposit" · "Balance cannot exceed ₹1,00,00,000". Success → sheet closes, snackbar "₹50,000.00 added. Balance ₹1,35,874.00".

### 4.9 Order history (F7)
```
┌──────────────────────────────────────────────────┐
│ ←  Order history                                 │
├──────────────────────────────────────────────────┤
│ TODAY                                            │  ← sticky date header
│ [BUY]  RELIANCE                   ₹14,126.00    │
│ 10:42  10 @ ₹1,412.60                            │
├──────────────────────────────────────────────────┤
│ [SELL] TCS                         ₹6,432.30    │
│ 10:15  2 @ ₹3,216.15           P&L −₹67.70      │
├──────────────────────────────────────────────────┤
│ 18 DEC 2026                                      │
│ ...                                              │
└──────────────────────────────────────────────────┘
```
Empty: 🧾 "No orders yet" · "Your executed orders will show here."

### 4.10 Market feed settings (debug, F1)
```
┌──────────────────────────────────────────────────┐
│ ←  Market feed settings                          │
├──────────────────────────────────────────────────┤
│ Feed running                             [ ●━ ]  │  ← pause toggle
│                                                  │
│ Tick rate per stock                              │
│ ( Normal 1/s ) ( Busy 5/s ) ( Stress 10/s )      │  ← preset chips
│ ━━━━━━━━●━━━━━━━━━━━━━━━━━━━━━━━━━━━━  2.0/s    │  ← slider 0.5–20
│                                                  │
│ ≈ 20 ticks/sec across 10 stocks                  │  ← caption
│                                                  │
│ ── Debug ──                                      │
│ Show performance overlay                 [ ━○ ]  │  ← for stress demo in video
│ Reset prices to base                      ›     │
└──────────────────────────────────────────────────┘
```

---

## 5. Interaction & state rules

| Rule | Detail |
|---|---|
| Live binding | Every price widget subscribes to **one symbol**; rows never re-render because another symbol ticked. |
| Row identity | Lists key rows by **symbol** (watchlist, market, holdings) — never by index. |
| Flash | Triggered by price change of that symbol only; direction compares to previous LTP (not prevClose). |
| Snapshot on open | Any screen/ticket shows the current price immediately on open. |
| Loading | Startup shows a brief splash while storage loads; no spinners elsewhere (all local). |
| Errors | Inline for input; snackbar for non-blocking failures (e.g. save failed). |
| Accessibility | Gain/loss also conveyed by sign (+/−), not colour alone; tap targets ≥ 48. |
