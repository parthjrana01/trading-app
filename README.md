# Mock Trading App (Flutter)

A small stock-trading app driven by a simulated live market feed for 10 NSE stocks. It covers watchlists, live prices, a buy/sell ticket and holdings with live P&L. Everything runs on the device, with no backend and no API keys.

## Download

**Android APKs:** [latest release](https://github.com/parthjrana01/trading-app/releases/latest). Use `arm64-v8a` for almost any modern phone, or `universal` for anything else.

## Run it

```bash
flutter pub get
flutter run            # pick any connected device, emulator, Chrome or desktop
```

- Requires **Flutter stable** (built with Flutter 3.50 / Dart 3.14). There are no other setup steps.
- Platforms: **Android**, **iOS** and **web** (`flutter run -d chrome` is the quickest way to try it without a device). Desktop folders were removed because the app is designed for phones.
- Tests: `flutter test` (160 tests). Static checks: `flutter analyze`.

**Demo tip:** open **Account → Market feed settings**. Pick **Stress** (10 ticks/s per stock, 100/s in total) or drag the slider to 20/s per stock. Then turn on **Show performance overlay** to watch frame times under load.

## Features

| | |
|---|---|
| **Watchlists** | Multiple lists. You can create, rename, delete, add stocks from a picker, drag to reorder, and swipe to remove (with Undo). At least one list always exists, and a stock can appear only once per list. Lists are persisted. |
| **Live prices** | One mock feed is the single source of prices for every screen. Each price flashes green or red when it changes. The tick rate can be set from 0.5 to 20 per stock per second, and the feed can be paused. The last prices are persisted. |
| **Buy / Sell ticket** | Shows the live LTP and order value. Quantity is validated inline: empty, decimal, zero, too large, insufficient balance, not held, more than held. The order executes at the LTP **at the moment you submit**. A confirmation screen follows. |
| **Holdings** | Each row shows quantity, average cost, LTP, current value, P&L ₹ and P&L %, all live. You can sort by P&L (default, high to low), P&L ascending, symbol or value. The summary card always equals the sum of the rows. There is an empty state. |
| **Wallet** | Starts with ₹1,00,000 and has an Add funds sheet. Order history is grouped by day. The wallet, holdings and orders are all persisted. |

## Architecture

Clean architecture, organised by feature, with **bloc/cubit** for state. `setState` is never used to hold app state. The only `StatefulWidget`s own an `AnimationController` or a `TextEditingController`.

```
lib/
├── app/        composition root (DI), router, theme, app shell
├── core/       money, formatting, Result type, async utils, storage, clock
└── features/
    ├── market/     feed simulator, quotes, feed settings
    ├── watchlist/  lists and their editing
    ├── portfolio/  wallet, orders, holdings, ticket
    └── account/    account tab
        each feature: domain/ (entities, use cases, interfaces)
                      data/   (repositories, DTOs, data sources)
                      presentation/ (blocs/cubits, pages, widgets)
```

- **Dependencies point inwards.** The domain layer is plain Dart. A feature may use another feature's *domain* only, never its data or presentation layer. The router composes features through callbacks.
- **DI with get_it.** `configureDependencies()` (`app/di/injection.dart`) builds and loads everything once and registers it against its interface. Classes still take their dependencies through constructors. Only composition points (the app root, a page's `BlocProvider`) look services up, so classes stay testable without the locator.
- **Expected failures are values.** Use cases return a sealed `Result<T, Failure>`, and the UI maps each failure to a message with an exhaustive `switch`.

### Realtime pipeline

```
MockMarketFeed (one jittered timer per stock, random walk on the ₹0.05 grid, ±20% band)
  → MarketDataRepository (builds Quotes, coalesces ticks per 16 ms frame window)
  → QuotesCubit (merges each batch)
  → QuoteSelector (BlocSelector per symbol) → PriceFlash (AnimationController)
```

- **One tick, one row.** A tick rebuilds only the widgets that show *that* symbol, and each price cell sits in a `RepaintBoundary`. Tests verify this with build counters.
- **Bounded rebuilds.** At 100+ ticks/s, rebuilds stay at about one per frame, because ticks are batched per frame window.
- **Steady holdings.** The holdings list updates values on every tick but re-sorts at most every 500 ms, so rows don't jump around.
- **Paused in the background.** The feed pauses when the app goes to the background and saves the last prices.

### Money

- **No `double` anywhere money is involved.** Amounts are integer **paise** (`Money`), and percentages are integer **basis points** (`Percent`).
- **One rounding rule.** All division rounds half away from zero, in one place.
- **Holdings store total cost, not average price.** An average can be a fraction of a paisa (₹1,000 for 3 shares); a total never is. So partial sells never leave stray paise, and the average is derived only for display.
- **Atomic writes.** The wallet, holdings and order history are saved as **one JSON document in one write**, so an order can never half-apply. A shared lock serialises orders and deposits, so two quick orders can't double-spend the balance.

### Persistence

The app stores versioned JSON documents through a small `KeyValueStore` interface backed by `shared_preferences`. Stored data is sanitised on load: unknown symbols and malformed entries are dropped, and a corrupt document falls back to defaults instead of crashing.

## Decisions and assumptions

| Decision | Choice |
|---|---|
| Starting balance | ₹1,00,000, plus Add funds (whole rupees, ₹100 to ₹10,00,000 per deposit, balance capped at ₹1 crore) |
| Market hours | Always open |
| Previous close | Fixed base price per stock; change % is measured against it |
| Order type | Market orders only, filled in full at the LTP at submit; no fees |
| Quantity | Whole shares, 1 to 1,00,000 per order |
| Sell proceeds | Credited to the wallet immediately; realized P&L is shown on the confirmation screen and in history |
| Price moves while the ticket is open | The ticket re-validates on every tick. If the price moves between your last view and submit, the order is re-checked at the new price, and if that fails you see "Price moved…" |

The full product and design notes are in [`docs/PRD.md`](docs/PRD.md), [`docs/DESIGN.md`](docs/DESIGN.md) and [`docs/LLD.md`](docs/LLD.md).

## Tests

```bash
flutter test
```

| Layer | What is covered |
|---|---|
| Domain | Money and rounding, the order maths (average-cost re-weighting, partial and full sells, realized P&L), quantity and funds validation, totals equal to the sum of rows |
| Data | Price simulator bounds and grid, feed rate under stress, tick batching, persistence round-trips, corrupt or malicious stored data |
| Blocs | Watchlist rollback when a save fails, serialised edits, ticket live validation, droppable submit, price-moved rejection, holdings re-sort throttling |
| Widgets | Per-symbol rebuilds, reorder keeps each row's price binding, inline errors, empty states, add funds |
| End to end | Watchlist → ticket → buy → confirmation → holdings → account → restart with all state restored |
