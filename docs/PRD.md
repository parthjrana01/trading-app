# PRD — Mock Trading App (Flutter)

| | |
|---|---|
| **Status** | Draft v1 |
| **Platform** | Flutter (stable), Android + iOS |
| **Backend** | None — in-app mock market-data feed, local persistence |

---

## 1. Overview

A simulated stock-trading app for 10 NSE stocks. A mock feed streams live prices; users track stocks in watchlists, watch the live market, place market Buy/Sell orders against a virtual wallet, and track their portfolio with live P&L.

### Goals
- Realtime prices that stay smooth under stress (50–100+ ticks/sec overall).
- Exact money math — no floating-point drift anywhere.
- All user data survives app restarts.
- Clean, dense, readable UI for numbers.

### Non-goals
- Real market data, authentication, or any network calls.
- Limit/stop orders, intraday/margin products, charges/taxes, market hours.
- Charts, news, stock search beyond the 10 symbols.

---

## 2. Key decisions & assumptions

| # | Decision |
|---|---|
| D1 | Starting wallet balance is **₹1,00,000.00**. Users can **add funds** (see F5). |
| D2 | A **Sell credits the wallet** with `qty × LTP at submit` and reduces holding qty. |
| D3 | **Last LTPs are persisted** and restored on launch, so P&L is continuous across restarts. |
| D4 | **Previous close** is a fixed base price per stock (table §9). Change / change % are always vs. this. |
| D5 | Market is **always open**. No trading hours. |
| D6 | A stock can appear **at most once per watchlist** (already-added stocks are disabled in the picker). |
| D7 | **At least one watchlist always exists.** First launch seeds "My Watchlist"; the last one cannot be deleted. |
| D8 | An **Orders** history screen is included. |
| D9 | Prices are clamped to **±20% of previous close** (circuit limit) and rounded to the **₹0.05 tick size**. |
| D10 | Money is stored as **integer paise** (₹1 = 100 paise). Quantities are integers. `double` is never used for money. |

---

## 3. Navigation & screens

Bottom navigation with 4 tabs:

```
┌──────────────┬──────────────┬──────────────┬──────────────┐
│  Watchlist   │    Market    │   Holdings   │   Account    │
└──────────────┴──────────────┴──────────────┴──────────────┘
```

| Screen | Purpose |
|---|---|
| **Watchlist** | Tabs of user watchlists; manage lists and stocks. |
| **Market** | All 10 stocks, live, with flash on update. |
| **Holdings** | Portfolio summary + sortable live holdings list. |
| **Account** | Wallet balance, Add funds, Order history, Debug settings (feed tick rate). |
| **Order ticket** (full-screen route) | Buy/Sell form for one stock. Opened from Watchlist / Market / Holdings rows. |
| **Order confirmation** (replaces ticket) | Result of an executed order. |
| **Stock picker** (bottom sheet) | Add stocks to the current watchlist. |

---

## 4. Feature specs

### F1. Market data feed (foundation)

The feed is the **single source of price data** for the whole app. No screen computes or caches prices on its own.

**Behaviour**
- Holds the latest quote per symbol: `ltp`, `prevClose`, `change`, `changePct`, `direction` (up/down/flat), `timestamp`.
- Emits ticks continuously. Each tick picks a stock and moves its price by a small random step (random walk; per-stock volatility ≈ 0.02–0.15% per tick), rounded to ₹0.05, clamped by D9, never ≤ 0.
- Ticks are **staggered** (jittered timers) rather than all 10 stocks updating on the same instant.
- Any consumer can read the **current snapshot synchronously** (so a screen opened later shows the current price immediately, never stale) and subscribe to updates for **one symbol** (so only that symbol's widgets update).

**Configuration** (Account → Debug settings)
| Setting | Default | Range |
|---|---|---|
| Ticks per second **per stock** | 1 | 0.5 – 20 (presets: Normal 1, Busy 5, Stress 10) |
| Pause feed | off | on/off |

**Lifecycle**
- Feed pauses when the app goes to background and resumes on foreground.
- Latest LTPs are saved periodically (throttled, ~every 2 s) and on app pause; restored on launch (D3). If missing or corrupt → fall back to base prices.

**Acceptance criteria**
- At 10 ticks/sec/stock (100/sec overall) the UI stays smooth in profile mode, with no visible jank.
- When a tick arrives, only widgets bound to that symbol update.
- Leaving a screen and coming back shows current prices instantly.

---

### F2. Market (live prices) screen

**Row:** symbol · company name · LTP · change · change %.

- On each price change the LTP cell **flashes** briefly (~300–400 ms): green background/text for up, red for down. No flash if the price did not change.
- Change / change % coloured green (> 0), red (< 0), neutral grey (= 0), with explicit `+` / `−` sign.
- Fixed list order (alphabetical / as configured). Scrolling stays smooth while ticking.
- Tap row → Order ticket for that stock.

**Acceptance criteria:** maps 1:1 to the assignment's Feature 2 scenarios (only affected cells change, smooth scroll, stress rate, up/down flash differs, prices current after navigation).

---

### F3. Watchlists

**Watchlist management**
- Watchlists shown as horizontal tabs, plus a "manage" action.
- **Create:** name required, trimmed, 1–20 chars, unique (case-insensitive). Max 10 watchlists.
- **Rename:** same rules.
- **Delete:** confirmation dialog. Disabled for the last remaining watchlist (D7).
- First launch seeds **"My Watchlist"** with RELIANCE, TCS, INFY, HDFCBANK, SBIN.

**Stocks in a watchlist**
- **Add:** "+" opens the stock picker listing all 10 stocks with live LTP; stocks already in this list are shown as added/disabled (D6). Multi-select allowed.
- **Reorder:** drag handle on each row; new order persists immediately.
- **Remove:** swipe-to-remove (with undo snackbar) or remove in edit mode.
- **Row:** symbol · LTP · change · change % (live, same flash as Market).
- **Tap row** → Order ticket pre-filled with that stock.
- **Empty state:** illustration/message "No stocks yet" + "Add stocks" button.

**Acceptance criteria**
- After restart, all watchlists, their names, order and contents are restored.
- After reorder, every row shows its own stock's live price (rows are bound by symbol, never by position).
- A removed stock stops updating immediately, and is absent after restart.
- The same stock in two watchlists always shows identical prices.

---

### F4. Order ticket (Buy / Sell)

**Layout:** stock header (symbol, live LTP, change %) · Buy | Sell toggle · Quantity input (with − / + steppers) · info lines · Submit button.

**Info lines**
- Buy: `Order value ≈ ₹X` and `Available balance ₹Y`.
- Sell: `Order value ≈ ₹X` and `Holding: N shares @ avg ₹Z`.
- Order value = `qty × current LTP`, recalculated live on every tick and every keystroke.

**Validation (inline, under the input; Submit disabled while invalid)**

| Case | Message |
|---|---|
| Empty | "Enter quantity" |
| Non-numeric / decimal (e.g. `2.5`) | "Quantity must be a whole number" |
| `0` or negative | "Quantity must be at least 1" |
| Too large (> 1,00,000) | "Max quantity per order is 1,00,000" |
| Buy: value > balance | "Insufficient balance. Need ₹X, available ₹Y" (+ "Add funds" link) |
| Sell: no holding | "You don't hold any {SYMBOL}" |
| Sell: qty > held | "You only hold N shares" |

**Submit (atomic)**
1. Read the LTP **once at the moment of submit**. This price is used for everything below.
2. Re-validate with that price (the price may have moved since the last render). If now invalid → stay on ticket, show the error (e.g. "Price moved — insufficient balance").
3. Buy: `balance −= value`; holding created or `qty` and cost updated (§6).
   Sell: `balance += value`; holding qty reduced; removed if qty reaches 0.
4. Record the order. Persist wallet, holdings, order together.
5. Replace the ticket with the **Confirmation** screen.

- Submit button is disabled while executing (no double orders from double taps).
- Pre-fill: opened from any row → stock pre-selected. Side defaults to **Buy** everywhere for consistency; the user toggles to Sell.

**Confirmation screen:** ✓ "Order executed" · side, symbol, qty · executed price · order value · new wallet balance · (Sell) realized P&L · buttons "View holdings" and "Done".

---

### F5. Wallet & Add funds

- Account tab shows **available balance**.
- **Add funds** bottom sheet: quick chips +₹10,000 / +₹50,000 / +₹1,00,000, or custom amount.
  - Whole rupees only; min ₹100; max ₹10,00,000 per deposit; balance cap ₹1,00,00,000.
  - Inline errors for invalid input. Success snackbar shows new balance.
- Balance persists across restarts.

---

### F6. Holdings

**Summary card (top):** Total invested · Current value · Total P&L ₹ · Total P&L %.

**Row:** symbol · qty · avg cost · LTP · current value · P&L ₹ · P&L % (green/red).

**Sorting:** P&L (default, high → low) · P&L (low → high) · Symbol (A–Z) · Current value (high → low). Ties broken by symbol.

**Behaviour**
- Values update live on every tick for that symbol only.
- List order re-evaluates as prices move (throttled to ~500 ms so rows don't jump on every tick); a row crossing from loss to gain moves to its correct position.
- Summary is computed from the **same price snapshot** as the rows, so it always equals the sum of the rows.
- Tap row → Order ticket for that stock.
- Empty state: "No holdings yet" + "Explore market" button.

---

### F7. Orders history

- Reverse-chronological list: time · side badge (BUY green / SELL red) · symbol · qty · executed price · order value.
- Empty state: "No orders yet".
- Persists across restarts. Only executed orders are recorded (invalid orders never reach submission).

---

## 5. Data model (conceptual)

| Entity | Fields |
|---|---|
| **Stock** | `symbol`, `name`, `basePrice` (= prevClose, paise) |
| **Quote** (in memory + LTP persisted) | `symbol`, `ltp`, `prevClose`, `timestamp` → derived `change`, `changePct`, `direction` |
| **Watchlist** | `id`, `name`, `symbols` (ordered list), `createdAt` |
| **Wallet** | `balance` (paise) |
| **Holding** | `symbol`, `qty`, `totalCost` (paise) → derived `avgCost` |
| **Order** | `id`, `symbol`, `side`, `qty`, `price` (paise), `value` (paise), `realizedPnl` (sell only, paise), `executedAt` |

---

## 6. Calculations & money rules

All amounts are integers in **paise**. Conversion to `₹1,23,456.78` happens only in the UI.

| Value | Formula |
|---|---|
| change | `ltp − prevClose` |
| change % | `change / prevClose × 100` |
| order value | `qty × ltp` (exact integer) |
| current value | `qty × ltp` |
| invested | `totalCost` |
| P&L | `currentValue − totalCost` |
| P&L % | `P&L / totalCost × 100` |
| avg cost (display) | `totalCost / qty`, rounded to 2 decimals for display only |
| Summary P&L % | `ΣP&L / ΣtotalCost × 100` (**not** an average of row %) |

**Why `totalCost` instead of storing avg price:** avg price can be a fraction of a paisa (e.g. ₹100.333…). Storing total cost keeps everything exact.

- **Buy:** `qty += q`, `totalCost += q × price`.
- **Sell:** `costRemoved = round(totalCost × q / qty)` (half-up, to paise); `realizedPnl = q × price − costRemoved`; `qty −= q`; `totalCost −= costRemoved`. When qty becomes 0, the holding is deleted (so no leftover cost).
- Percentages are computed for display only (2 decimals) and never fed back into money math.

**Display formatting**
- Indian digit grouping: `₹1,00,000.00`. Always 2 decimals for prices and money.
- Explicit sign on change / P&L: `+₹12.50`, `−₹3.05`, `+1.24%`.
- Tabular (fixed-width) digits, right-aligned, so numbers don't jitter as they change.

---

## 7. Error & edge cases

| Area | Case | Handling |
|---|---|---|
| Persistence | Corrupt / unreadable stored data | Log, fall back to defaults for that store, don't crash. |
| Persistence | Write fails | Keep in-memory state, show a non-blocking error. |
| Ticket | Price moves between render and submit | Execute at submit-time price; re-validate; show error if now invalid. |
| Ticket | Double tap Submit | Button disabled while executing. |
| Ticket | Holding sold elsewhere while ticket open | Sell validation is live; reflects current holding. |
| Watchlist | Duplicate / blank name | Inline error. |
| Watchlist | Delete last list | Action disabled with explanation. |
| Feed | Price would go ≤ 0 or beyond ±20% | Clamped. |
| Feed | App backgrounded | Feed paused; resumes with last prices. |
| Wallet | Deposit over limits | Inline error. |

---

## 8. Non-functional requirements

- **Performance:** 60 fps on a mid-range device in profile mode at 100 ticks/sec overall; per-symbol updates; no full-list rebuilds on ticks.
- **Run:** `flutter pub get && flutter run` with no extra setup.
- **Code quality:** layered architecture, unit tests for money math, feed, and order execution; widget tests for key flows.
- **Commits:** small, meaningful commits per feature/step.

---

## 9. Stocks & base prices (previous close)

| Symbol | Company | Base price (₹) |
|---|---|---|
| RELIANCE | Reliance Industries | 1,412.60 |
| TCS | Tata Consultancy Services | 3,215.80 |
| INFY | Infosys | 1,568.45 |
| HDFCBANK | HDFC Bank | 982.30 |
| ICICIBANK | ICICI Bank | 1,365.25 |
| SBIN | State Bank of India | 812.70 |
| ITC | ITC | 418.35 |
| LT | Larsen & Toubro | 3,642.10 |
| BHARTIARTL | Bharti Airtel | 1,948.55 |
| AXISBANK | Axis Bank | 1,128.90 |

---

## 10. Demo video checklist

1. Market screen ticking → switch to Stress rate in Debug settings → still smooth.
2. Create/rename/delete watchlist, add stocks, drag reorder, swipe remove, empty state.
3. Same stock in two watchlists shows same price.
4. Tap row → ticket; live LTP/value; invalid qty errors; insufficient balance; add funds.
5. Buy → confirmation → Holdings row appears; buy again → avg cost updates.
6. Holdings sort; summary equals rows; sell all → row removed.
7. Orders history.
8. Kill and relaunch app → everything restored, prices continue from last LTP.
