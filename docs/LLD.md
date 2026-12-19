# LLD — Mock Trading App

Low-level design for implementation. Read with [PRD.md](PRD.md) (what) and [DESIGN.md](DESIGN.md) (look).

| | |
|---|---|
| **Flutter / Dart** | 3.50 stable / 3.14 |
| **Architecture** | Clean Architecture, feature-first |
| **State management** | `flutter_bloc` (Cubit by default, Bloc where event concurrency matters) |
| **`setState`** | Not used. Local UI state lives in cubits; animations use `AnimationController` |

---

## 1. Architecture

### 1.1 Layers and dependency rule

```
presentation  ──▶  domain  ◀──  data
(widgets, blocs)   (entities, repository interfaces, use cases)   (repository impls, data sources, DTOs)
```

- **Domain** is pure Dart: no Flutter, no `shared_preferences`, no JSON. It holds entities, value objects, failures, repository **interfaces** and use cases.
- **Data** implements domain interfaces: mock feed, local storage, DTO ↔ entity mapping.
- **Presentation** depends only on domain: blocs call use cases (writes) and repositories (reads and streams). Widgets never touch repositories directly.
- **Composition root** (`app/di`) is the only place that knows concrete classes. Services are registered in `get_it` (`configureDependencies`) against their interfaces; classes still receive dependencies through constructors, and only composition points (app root, page-level `BlocProvider`) look them up.

### 1.2 Cross-feature rules
- A feature may import another feature's **domain** only, never its data or presentation.
- Shared building blocks (Money, Result, formatting, storage, base widgets) live in `core/`.
- `market` is the upstream of everything: watchlist, holdings and the ticket all read prices from `MarketDataRepository` (PRD F1: single source of truth).

### 1.3 Packages

| Package | Why |
|---|---|
| `flutter_bloc`, `bloc` | State management |
| `bloc_concurrency` | `droppable()` on order submit, so double taps never place two orders |
| `equatable` | Value equality for states and entities, so `BlocSelector` rebuilds only on real change |
| `go_router` | Declarative routes, `StatefulShellRoute` keeps tab state |
| `shared_preferences` | Local persistence (JSON documents). Works on every platform, no setup |
| **dev:** `bloc_test`, `mocktail`, `fake_async` | Bloc tests, mocks, deterministic timers |

**Deliberately not used:** code generation (freezed / json_serializable / hive adapters) to keep `flutter pub get && flutter run` with zero extra steps; `decimal`/`intl` because money is integer paise with a small in-house formatter (fully unit tested).

---

## 2. Folder structure

```
lib/
├── main.dart                         # calls bootstrap()
├── app/
│   ├── bootstrap.dart                # error hooks, BlocObserver, build deps, load stores, runApp
│   ├── app.dart                      # MaterialApp.router + app-scoped providers + lifecycle hook
│   ├── di/app_dependencies.dart      # composition root: builds every repo / use case
│   ├── router/app_router.dart        # go_router config, route names
│   ├── shell/home_shell.dart         # bottom NavigationBar for StatefulShellRoute
│   └── theme/
│       ├── app_theme.dart            # light + dark ThemeData from seed
│       └── trading_colors.dart       # ThemeExtension: gain, loss, neutral, flashUp, flashDown
├── core/
│   ├── money/money.dart              # Money value object (int paise)
│   ├── money/percent.dart            # basis-point percent (int), display only
│   ├── result/result.dart            # sealed Result<T, F>
│   ├── formatting/inr_formatter.dart # ₹1,00,000.00, signs, U+2212 minus
│   ├── storage/key_value_store.dart  # interface + SharedPreferences impl
│   ├── time/clock.dart               # injectable clock
│   ├── id/id_generator.dart
│   ├── async/tick_batcher.dart       # coalesce ticks per frame window
│   ├── async/throttler.dart
│   ├── logging/app_logger.dart
│   └── widgets/                      # EmptyState, MoneyText, ChangeText, TabularText
└── features/
    ├── market/
    │   ├── domain/
    │   │   ├── entities/ stock.dart, quote.dart, tick_direction.dart, feed_config.dart
    │   │   ├── stock_catalog.dart                      # the 10 stocks + base prices
    │   │   └── repositories/ market_data_repository.dart, feed_settings_repository.dart
    │   ├── data/
    │   │   ├── datasources/ mock_market_feed.dart      # timers → raw ticks
    │   │   │                price_simulator.dart       # pure random-walk step
    │   │   │                ltp_local_data_source.dart # persisted last prices
    │   │   └── repositories/ market_data_repository_impl.dart, feed_settings_repository_impl.dart
    │   └── presentation/
    │       ├── cubit/ quotes_cubit.dart, feed_settings_cubit.dart
    │       ├── pages/ market_page.dart, feed_settings_page.dart
    │       └── widgets/ quote_row.dart, live_price_text.dart, price_flash.dart, feed_status_chip.dart
    ├── watchlist/
    │   ├── domain/
    │   │   ├── entities/ watchlist.dart
    │   │   ├── failures/ watchlist_failure.dart
    │   │   ├── repositories/ watchlist_repository.dart
    │   │   └── usecases/ create_watchlist.dart, rename_watchlist.dart, delete_watchlist.dart,
    │   │                 add_stocks.dart, remove_stock.dart, reorder_stocks.dart,
    │   │                 watchlist_name_policy.dart
    │   ├── data/ models/watchlist_dto.dart, repositories/watchlist_repository_impl.dart
    │   └── presentation/
    │       ├── cubit/ watchlist_cubit.dart, watchlist_name_cubit.dart, stock_picker_cubit.dart
    │       ├── pages/ watchlist_page.dart
    │       └── widgets/ watchlist_tabs.dart, watchlist_list.dart, watchlist_name_dialog.dart,
    │                    stock_picker_sheet.dart
    ├── portfolio/                    # wallet, holdings, orders, placing orders
    │   ├── domain/
    │   │   ├── entities/ portfolio.dart, holding.dart, order.dart, order_side.dart
    │   │   ├── failures/ order_failure.dart, funds_failure.dart
    │   │   ├── services/ quantity_parser.dart, order_executor.dart (pure ledger math)
    │   │   ├── repositories/ portfolio_repository.dart
    │   │   └── usecases/ place_order.dart, add_funds.dart, validate_order.dart
    │   ├── data/ models/portfolio_dto.dart, repositories/portfolio_repository_impl.dart
    │   └── presentation/
    │       ├── cubit/ portfolio_cubit.dart, holdings_cubit.dart, add_funds_cubit.dart
    │       ├── bloc/ order_ticket_bloc.dart (+ _event, _state)
    │       ├── pages/ holdings_page.dart, order_ticket_page.dart, order_confirmation_page.dart,
    │       │          order_history_page.dart
    │       └── widgets/ portfolio_summary_card.dart, holding_row.dart, sort_chips.dart,
    │                    side_toggle.dart, quantity_field.dart, add_funds_sheet.dart
    └── account/
        └── presentation/pages/account_page.dart

test/   mirrors lib/ (unit, bloc, widget tests)
```

---

## 3. Core building blocks

### 3.1 Money (no floating point anywhere)

```dart
final class Money implements Comparable<Money> {
  const Money.paise(this.paise);
  factory Money.rupees(int rupees) => Money.paise(rupees * 100);
  /// Parses "1412.60" / "1,412.6" exactly, without double. Throws FormatException.
  factory Money.parse(String text);

  final int paise;            // 64-bit int: max ≈ ₹9.2 × 10^16, far beyond any app value

  static const zero = Money.paise(0);
  Money operator +(Money o);
  Money operator -(Money o);
  Money operator -();
  Money times(int quantity);  // order value = price.times(qty), exact
  /// Proportional split with half-up rounding to the paisa (used for cost basis on sell).
  Money mulDiv(int numerator, int denominator);
  bool get isNegative; bool get isZero;
  // ==, hashCode, compareTo, <, >, <=, >=
}
```

**Percent** — computed as integer **basis points** (1 bp = 0.01%), rounded half away from zero:
`Percent.ofChange(change, base) → Percent(bps: (change.paise * 10000) ~/ base.paise, rounded)`. Displayed as `bps / 100` with 2 decimals. Never fed back into money math.

### 3.2 Result

```dart
sealed class Result<T, F> { const Result(); }
final class Ok<T, F> extends Result<T, F> { const Ok(this.value); final T value; }
final class Err<T, F> extends Result<T, F> { const Err(this.failure); final F failure; }
```
Expected business outcomes (insufficient funds, duplicate name) are `Err` values, matched with `switch`. Exceptions are only for unexpected faults (storage crashes), caught at the repository boundary.

### 3.3 Formatting — `InrFormatter`
- `money(Money)` → `₹1,00,000.00` (Indian grouping: last 3 digits, then pairs).
- `signedMoney(Money)` → `+₹12.50` / `−₹3.05` / `₹0.00`.
- `signedPercent(Percent)` → `+1.24%` / `−0.40%` / `0.00%`.
- `quantity(int)` → `1,250`.
- Pure functions on ints; unit tested with edge cases (0, negatives, < ₹1, crore values).

### 3.4 Storage — `KeyValueStore`

```dart
abstract interface class KeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}
```
Implementation: `SharedPreferencesAsync`. Tests use `InMemoryKeyValueStore`.

| Key | Content | Written when |
|---|---|---|
| `watchlists.v1` | all watchlists + selected id | every watchlist change |
| `portfolio.v1` | balance + holdings + orders (**one document**) | every order / deposit |
| `quotes.ltp.v1` | `{symbol: ltpPaise}` | throttled ~2 s, and on app pause |
| `feed.config.v1` | tick rate, paused flag | on change |

Every document has `"schemaVersion": 1`. **Why one portfolio document:** wallet, holding and order change together on an order, so one write makes the update atomic. There is no state where money left the wallet but the holding wasn't saved. Corrupt or unreadable JSON → log, fall back to defaults for that key, never crash.

### 3.5 Utilities
- `Clock` (`DateTime now()`), `IdGenerator` (time + counter): injected for deterministic tests.
- `TickBatcher<K, V>`: collects keyed updates, keeps the latest per key, flushes at most once per window (default 16 ms) as one `Map<K, V>`.
- `Throttler`: run at most once per duration (trailing call kept). Used for LTP persistence and the holdings re-sort.

---

## 4. Domain model

### 4.1 Market

```dart
class Stock extends Equatable { final String symbol; final String name; final Money basePrice; }

enum TickDirection { up, down, flat }

class Quote extends Equatable {
  final String symbol;
  final Money ltp;
  final Money prevClose;        // = Stock.basePrice
  final TickDirection direction;// vs previous tick (drives flash)
  final int sequence;           // increments every tick (restarts flash even if same direction)
  final DateTime updatedAt;

  Money get change => ltp - prevClose;
  Percent get changePercent => Percent.ofChange(change, prevClose);
}

class FeedConfig extends Equatable {
  final double ticksPerSecondPerStock; // 0.5 … 20 (config, not money)
  final bool paused;
}
```

```dart
abstract interface class MarketDataRepository {
  List<Stock> get stocks;                         // the 10, fixed order
  Quote quoteOf(String symbol);                   // synchronous latest snapshot
  Map<String, Quote> get snapshot;                // all latest quotes
  Stream<Map<String, Quote>> get quoteBatches;    // coalesced changed quotes, ≤ 1 per frame window
  Future<void> start(); void pause(); void resume();
  void updateConfig(FeedConfig config);
  Future<void> resetToBasePrices();
  Future<void> persistNow();                      // called on app pause
}
```

### 4.2 Watchlist

```dart
class Watchlist extends Equatable {
  final String id; final String name; final List<String> symbols; // ordered, unique
}
abstract interface class WatchlistRepository {
  WatchlistsState get current;               // lists + selectedId (domain object)
  Stream<WatchlistsState> watch();
  Future<void> save(WatchlistsState state);
}
sealed class WatchlistFailure { … }
// NameEmpty, NameTooLong(max), NameDuplicate, LimitReached(max), CannotDeleteLast,
// StockAlreadyInList(symbol), UnknownStock(symbol), NotFound
```
`WatchlistNamePolicy` (trim, 1–20 chars, unique case-insensitive) is shared by the create and rename use cases and by `WatchlistNameCubit` for live dialog validation.

### 4.3 Portfolio

```dart
enum OrderSide { buy, sell }

class Holding extends Equatable {
  final String symbol; final int quantity; final Money totalCost;
  Money get averageCost => totalCost.mulDiv(1, quantity);   // display only
  Money currentValue(Money ltp) => ltp.times(quantity);
  Money pnl(Money ltp) => currentValue(ltp) - totalCost;
}

class Order extends Equatable {
  final String id; final String symbol; final OrderSide side;
  final int quantity; final Money price; final Money value;
  final Money? realizedPnl;   // sell only
  final DateTime executedAt;
}

class Portfolio extends Equatable {
  final Money balance;
  final Map<String, Holding> holdings;
  final List<Order> orders;   // newest first
  static final initial = Portfolio(balance: Money.rupees(100000), holdings: {}, orders: []);
}

abstract interface class PortfolioRepository {
  Portfolio get current;
  Stream<Portfolio> watch();
  Future<void> save(Portfolio portfolio);  // single atomic write
}

sealed class OrderFailure { … }
// QuantityEmpty, QuantityNotWholeNumber, QuantityTooSmall, QuantityTooLarge(max),
// InsufficientFunds(required, available), NoHolding(symbol), InsufficientHoldings(held),
// PriceUnavailable, PersistenceFailed

sealed class FundsFailure { … }
// AmountEmpty, AmountInvalid, BelowMinimum(min), AboveMaximum(max), BalanceCapExceeded(cap)
```

### 4.4 Use cases and services

| Use case / service | Signature | Rule source |
|---|---|---|
| `QuantityParser` | `Result<int, OrderFailure> parse(String raw)` | PRD F4 table |
| `ValidateOrder` | `Result<OrderPreview, OrderFailure> call({portfolio, symbol, side, qty, price})` | balance / holding checks (used live by the ticket) |
| `OrderExecutor` (pure) | `ExecutionResult execute(Portfolio p, OrderRequest r, Money price, DateTime at, String id)` | ledger math (§6 PRD) |
| `PlaceOrder` | `Future<Result<Order, OrderFailure>> call({symbol, side, rawQuantity})` | see §7.2 |
| `AddFunds` | `Future<Result<Portfolio, FundsFailure>> call(String rawRupees)` | PRD F5 |
| Watchlist use cases | `Future<Result<WatchlistsState, WatchlistFailure>> call(...)` | PRD F3 |

**Ledger math in `OrderExecutor`:**
- Buy: `balance −= price × q`; holding `qty += q`, `totalCost += price × q`.
- Sell: `balance += price × q`; `costRemoved = totalCost.mulDiv(q, qty)` (half-up); `realizedPnl = price × q − costRemoved`; `qty −= q`; `totalCost −= costRemoved`; remove the holding at qty 0.

All of it is pure: same input gives the same output, so it is exhaustively unit tested.

---

## 5. Realtime pipeline (the core of the app)

### 5.1 Flow

```mermaid
flowchart LR
  T[MockMarketFeed\n10 jittered timers] -->|RawTick| R[MarketDataRepositoryImpl\nlatest Map&lt;symbol,Quote&gt;]
  R -->|TickBatcher 16 ms| S[(quoteBatches stream)]
  R -.throttled 2 s.-> P[(quotes.ltp.v1)]
  S --> Q[QuotesCubit\napp-scoped]
  S --> H[HoldingsCubit]
  S --> O[OrderTicketBloc]
  Q -->|BlocSelector per symbol| W1[QuoteRow AXISBANK]
  Q --> W2[QuoteRow TCS ...]
```

### 5.2 Mock feed (`MockMarketFeed` + `PriceSimulator`)
- **One timer per stock**, each rescheduling itself after `mean = 1 / rate` seconds with ±50% jitter. Ticks are staggered naturally, and the per-stock rate is exact on average.
- `PriceSimulator.next(ltp, base, random)`: step = `round(ltp × σ × gaussian / 5 paise)` ticks of ₹0.05 (σ per stock ≈ 0.02–0.15%), clamped to `[base × 0.8, base × 1.2]` on the tick grid, min ₹0.05. A zero step emits nothing (no fake "flash").
- `Random` is injected (seeded in tests). Pause cancels the timers, resume restarts them, and config changes re-arm them with the new rate.
- Ticks are generated on the main isolate. At ≤ 200 ticks/s it's microseconds of work, so an isolate would add complexity with no gain.

### 5.3 Repository
- On `start()`: load persisted LTPs (fallback: base price), build initial quotes, start the feed.
- On each raw tick: build a new `Quote` (direction vs previous LTP, `sequence + 1`), store it in the map, push it to the `TickBatcher`.
- The batcher flushes `Map<String, Quote>` (only the changed symbols) at most every 16 ms. **At 100 ticks/s the UI receives ≤ 60 updates/s, regardless of the tick rate.**
- `quoteOf(symbol)` always returns the latest value, so a screen opened late is never stale.

### 5.4 Rebuild strategy (only affected cells rebuild)

| Widget | Listens to | Rebuilds when |
|---|---|---|
| `MarketPage` / watchlist list | list of symbols only | symbols added / removed / reordered |
| `QuoteRow` static part (symbol, name) | nothing (`const`) | never |
| `LivePriceText` | `BlocSelector<QuotesCubit, QuotesState, Quote>` for **its symbol** | its quote changes |
| `PriceFlash` | `Quote.sequence` + `direction` | runs a 400 ms `AnimationController` tween; no `setState` |
| Holdings row | `BlocSelector<HoldingsCubit, …, HoldingRowVm>` by symbol | that row's numbers change |
| Holdings list | `BlocSelector` on `List<String> order` | order changes (≤ every 500 ms) |
| Summary card | `BlocSelector` on `PortfolioSummaryVm` | totals change |

Also: `ListView.builder` with `itemExtent` (64 / 88), `RepaintBoundary` around each live price cell, `ValueKey(symbol)` on every row, and tabular-figure text so width doesn't change.

### 5.5 Lifecycle
- `App` registers an `AppLifecycleListener`: `onPause/onHide` → `repository.pause()` + `persistNow()`; `onResume` → `resume()`.
- Prices continue from the last LTP (PRD D3).

---

## 6. Presentation: blocs and cubits

### 6.1 Scope

| Bloc / Cubit | Scope | Responsibility |
|---|---|---|
| `QuotesCubit` | App | Mirrors `snapshot`, merges each batch into `QuotesState(Map<String, Quote>)` |
| `FeedSettingsCubit` | App | Rate / pause / reset; persists `FeedConfig`, pushes it to the repository |
| `WatchlistCubit` | App | Lists, selection, edit mode; calls watchlist use cases, exposes failures |
| `PortfolioCubit` | App | Balance, holdings, orders from `PortfolioRepository.watch()` |
| `HoldingsCubit` | Holdings tab | Combines portfolio + quotes into row VMs, summary and sorted order |
| `OrderTicketBloc` | Ticket route | Form state, live preview, submit |
| `AddFundsCubit` | Sheet | Amount input, validation, submit |
| `WatchlistNameCubit` | Dialog | Live name validation for create / rename |
| `StockPickerCubit` | Sheet | Multi-select, already-added symbols disabled |

### 6.2 States (sketch)

```dart
class QuotesState extends Equatable { final Map<String, Quote> quotes; }

class WatchlistState extends Equatable {
  final List<Watchlist> lists; final String selectedId; final bool editing;
  final WatchlistFailure? lastFailure;      // one-shot, shown in a snackbar via BlocListener
}

class HoldingsState extends Equatable {
  final Map<String, HoldingRowVm> rows;     // by symbol
  final List<String> order;                 // sorted symbols
  final HoldingsSort sort;                  // pnlDesc (default), pnlAsc, symbol, valueDesc
  final PortfolioSummaryVm summary;         // invested, current, pnl, pnl%
}

class OrderTicketState extends Equatable {
  final String symbol; final OrderSide side; final String rawQuantity;
  final Quote quote;                        // live
  final Money balance; final Holding? holding;
  final OrderFailure? validationError;      // inline, recomputed on every change
  final Money? projectedValue;
  final SubmitStatus status;                // idle, submitting, success(Order), failure(OrderFailure)
}
```

### 6.3 `HoldingsCubit` details
- Subscribes to `portfolioRepository.watch()` and `marketData.quoteBatches`.
- Recomputes the row VMs and the summary **from the same quote snapshot** in one pass, so the summary always equals the sum of the rows.
- Re-sort: computed on each update, but `order` is only emitted when it differs **and** ≥ 500 ms has passed since the last re-order (a trailing timer applies the pending order). Ties are broken by symbol, so the order is stable.

### 6.4 `OrderTicketBloc` (Bloc, not Cubit)

Events: `TicketStarted(symbol, side)`, `SideChanged`, `QuantityChanged(raw)`, `QuantityStepped(+1/−1)`, `QuoteUpdated(quote)` (internal, from the stream), `PortfolioUpdated` (internal), `SubmitPressed`.

- `SubmitPressed` uses **`droppable()`**: while a submit is in flight, further presses are ignored at the event level, not just by a disabled button.
- Every input or quote event re-runs `ValidateOrder` with the **current** LTP, so the error and projected value are always live.

### 6.5 UI conventions
- One-shot effects (navigation, snackbars) use `BlocListener`, never side effects in `build`.
- `TextEditingController`s live in small `StatefulWidget`s (lifecycle only, no `setState`); text changes dispatch events.
- No business logic in widgets; widgets format VMs with `InrFormatter`.

---

## 7. Key flows

### 7.1 Tick to pixel
1. Stock timer fires → `PriceSimulator` → `RawTick(symbol, ltp)`.
2. Repository builds a `Quote` and buffers it in the batcher.
3. After ≤ 16 ms the batch is emitted → `QuotesCubit.emit(merged)`.
4. All `BlocSelector`s compare `state.quotes[sym]`; only changed symbols rebuild `LivePriceText`; `PriceFlash` sees a new `sequence` and animates.

### 7.2 Place order

```mermaid
sequenceDiagram
  participant UI as TicketPage
  participant B as OrderTicketBloc
  participant U as PlaceOrder
  participant M as MarketDataRepository
  participant P as PortfolioRepository
  UI->>B: SubmitPressed (droppable)
  B->>B: status = submitting
  B->>U: call(symbol, side, rawQty)
  U->>U: QuantityParser.parse
  U->>M: quoteOf(symbol)  ← price frozen HERE
  U->>P: current
  U->>U: ValidateOrder(price) → may fail "price moved"
  U->>U: OrderExecutor.execute (pure)
  U->>P: save(newPortfolio)  ← one atomic write
  U-->>B: Ok(order) / Err(failure)
  B-->>UI: success → pushReplacement(confirmation, order)
```

- `PlaceOrder` holds a simple async lock, so two orders (e.g. from two tickets) never interleave read-modify-write.
- If `save` throws → `Err(PersistenceFailed)`, and in-memory state is not changed (the repository only updates its stream after a successful write).

### 7.3 App start
`main` → `bootstrap()`: set `FlutterError.onError` and `PlatformDispatcher.onError` → logger; set the `BlocObserver` (debug); `configureDependencies()` (get_it); **await** loading of the watchlist / portfolio / LTP / config stores (corrupt → defaults); `marketData.start()`; `runApp(TradingApp())`.

---

## 8. Navigation (`go_router`)

| Route | Screen | Notes |
|---|---|---|
| `/watchlist` · `/market` · `/holdings` · `/account` | Tabs | `StatefulShellRoute.indexedStack` keeps each tab's state |
| `/orders` | Order history | root navigator (full screen over the tabs) |
| `/feed-settings` | Feed settings | root navigator; also reached from the Market status chip, Back returns to the opener |
| `/trade/:symbol?side=buy` | Order ticket | root navigator (full screen over the tabs); unknown symbol → error screen |
| `/trade/confirmation` | Confirmation | `extra: Order`; opened with `pushReplacement` |
| — | Add funds, stock picker | `showModalBottomSheet`, not routes |
| — | Name dialog, delete confirm | `showDialog` |

---

## 9. Error and edge-case handling

| Where | Case | Handling |
|---|---|---|
| Storage | Corrupt JSON / wrong schema | `FormatException` caught in the repository → log → defaults for that key |
| Storage | Write throws | Use case returns `Err(PersistenceFailed)`; UI shows a snackbar; state unchanged |
| Ticket | Price ticks between view and submit | Price read at submit; re-validated; "Price moved — insufficient balance" |
| Ticket | Double tap | `droppable()` + disabled button |
| Ticket | Holding changed elsewhere | `PortfolioUpdated` event re-validates live |
| Ticket | Unknown symbol in route | Error screen with a back button |
| Feed | Clamp, min price, zero step | `PriceSimulator` guarantees; unit tested |
| Watchlist | Delete last / duplicate / limits | `WatchlistFailure` → inline (dialog) or snackbar |
| Global | Uncaught errors | Logged via bootstrap hooks; release builds show the default error widget |

---

## 10. Testing strategy

| Level | What | Tools |
|---|---|---|
| Unit | `Money` (parse, mulDiv rounding), `Percent`, `InrFormatter`, `QuantityParser`, `OrderExecutor` (buy, avg update, partial sell, full sell → removed, realized P&L), `PlaceOrder` (all failures, price-at-submit, persistence failure), `AddFunds`, watchlist use cases + name policy, `PriceSimulator` (seeded: tick grid, clamp, never ≤ 0) | `test`, `mocktail` |
| Async | `MockMarketFeed` rate and pause; `TickBatcher` coalescing; `Throttler` | `fake_async` |
| Data | Repositories with `InMemoryKeyValueStore`: round trip, corrupt data → defaults, schema version | `test` |
| Bloc | `QuotesCubit`, `WatchlistCubit`, `HoldingsCubit` (summary == Σ rows, re-sort when a row crosses from loss to gain, 500 ms throttle), `OrderTicketBloc` (live preview, validation, droppable submit), `AddFundsCubit` | `bloc_test` |
| Widget | `QuoteRow` rebuilds only for its symbol (build counter); reorder keeps the binding; ticket inline errors; empty states | `flutter_test` |

Target: domain + data ≥ 90% line coverage; every PRD "expected scenario" has at least one test.

---

## 11. Code quality
- `analysis_options.yaml`: `flutter_lints` + `strict-casts`, `strict-inference`, `strict-raw-types`, plus rules such as `prefer_const_constructors`, `prefer_final_locals`, `always_declare_return_types`, `avoid_print`, `require_trailing_commas`, `unawaited_futures`, `directives_ordering`.
- `dart format` + `flutter analyze` clean before each commit.
- Small files (one class per file for entities, use cases and blocs); public APIs documented with `///`.

---

## 12. Implementation order and commit plan

Each line is one (or a few) small commits, conventional style (`feat:`, `test:`, `chore:`, `docs:`).

1. `chore:` project setup — dependencies, lints, folder skeleton, docs (PRD / DESIGN / LLD)
2. `feat(core):` Money + Percent + tests
3. `feat(core):` InrFormatter + tests
4. `feat(core):` Result, Clock, IdGenerator, KeyValueStore (+ in-memory fake), TickBatcher, Throttler + tests
5. `feat(app):` theme (TradingColors extension), router skeleton, bottom-nav shell, bootstrap
6. `feat(market):` domain (Stock catalog, Quote, FeedConfig, repository interface)
7. `feat(market):` PriceSimulator + MockMarketFeed + tests
8. `feat(market):` MarketDataRepositoryImpl (batching, LTP persistence, lifecycle) + tests
9. `feat(market):` QuotesCubit, QuoteRow / LivePriceText / PriceFlash, Market page
10. `feat(market):` feed settings (cubit, page, status chip)
11. `feat(watchlist):` domain + use cases + tests
12. `feat(watchlist):` repository + persistence + tests
13. `feat(watchlist):` cubit + page (tabs, list, reorder, swipe remove, empty state)
14. `feat(watchlist):` name dialog + stock picker
15. `feat(portfolio):` domain (entities, QuantityParser, OrderExecutor) + tests
16. `feat(portfolio):` PlaceOrder, AddFunds, repository + tests
17. `feat(portfolio):` OrderTicketBloc + ticket page + confirmation
18. `feat(portfolio):` HoldingsCubit + holdings page
19. `feat(account):` account page, add funds sheet, order history
20. `test:` widget tests for key scenarios
21. `perf:` profile-mode pass at Stress rate, fixes
22. `docs:` README (run steps, architecture, decisions, test commands)
