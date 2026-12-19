# CLAUDE.md

Mock stock-trading app in Flutter: watchlists, a live mock price feed, a buy/sell ticket, holdings with live P&L, and a wallet. There is no backend; everything runs on the device. Product, design and architecture docs: `docs/PRD.md`, `docs/DESIGN.md`, `docs/LLD.md`. Read the relevant one before changing behaviour.

## Commands

```bash
flutter pub get
flutter analyze                 # must report "No issues found!"
flutter test                    # all must pass
dart fix --apply && dart format lib test   # run before committing
flutter run -d chrome           # quickest way to see the app on this machine
flutter build apk --release     # universal APK; add --split-per-abi --target-platform android-arm64 for arm64
```

Platforms: Android, iOS, web (desktop folders deliberately removed). Toolchain: Flutter 3.50 stable, Dart 3.14. `flutter pub get && flutter run` must keep working with **no extra steps**, so don't add code generation (freezed, json_serializable, build_runner).

## Flutter 3.50 specifics

- Material is a separate package: `import 'package:material_ui/material_ui.dart';`, **not** `package:flutter/material.dart`. `PlatformDispatcher` needs `import 'dart:ui' show PlatformDispatcher;`.
- Private named initialising formals are idiomatic (`required this._repo`) and `dart fix` produces them. Callers pass `repo:`.
- `ReorderableListView` uses `onReorderItem`, which gives the final index already adjusted.

## Architecture

Clean architecture, organised by feature:

```
lib/app/       composition root (app/di/injection.dart), router, theme, shell
lib/core/      money, formatting, Result, async utils, storage, clock, di (getIt)
lib/features/<market|watchlist|portfolio|account>/{domain,data,presentation}
```

Rules:
- **Domain is plain Dart**: no Flutter imports, no I/O. Use cases are pure where possible (`compute()`, then `commit`).
- **Cross-feature imports go to another feature's `domain/` only.** The router (`app/router/app_router.dart`) composes features through callbacks such as `onOpenTicket` and `onAddFunds`.
- **DI is get_it.** Register in `configureDependencies()` against the **interface** type. Classes still take dependencies through **constructors**. Call `getIt<T>()` only at composition points: the app root, or the `create:` of a page's `BlocProvider`. Never call it inside blocs, use cases or repositories.
- **State is bloc/cubit.** Use `setState` for nothing but controller lifecycles. A `StatefulWidget` exists only to own a `TextEditingController` or `AnimationController`, and it syncs with the bloc in `didUpdateWidget`. One-shot effects (navigation, snackbars) go in a `BlocListener`.
- **Expected failures are values**: return a sealed `Result<T, F>` (`Ok`/`Err`) and handle it with an exhaustive `switch`. User-facing text lives in `*_failure_message.dart` extensions.
- **Sub-pages** (order history, feed settings, ticket, confirmation) are routes on the **root navigator** (`parentNavigatorKey: _rootNavigatorKey`), not nested inside a tab branch.

### Money: never use `double`

- `Money` is integer **paise**; `Percent` is integer **basis points**. All division goes through `divideRounded` (rounds half away from zero), via `Money.mulDiv`.
- A `Holding` stores **total cost**, not average price. The average is derived for display only.
- Display only through `InrFormatter` (Indian grouping, U+2212 minus sign).
- The wallet, holdings and orders are **one document** (`portfolio.v1`), saved in one write. `PlaceOrder` and `AddFunds` share one `SerialLock`.

### Realtime pipeline

`MockMarketFeed` (per-stock timers) → `MarketDataRepositoryImpl` (builds Quotes, `TickBatcher` with a 16 ms window) → `QuotesCubit` → `QuoteSelector` (a `BlocSelector` per symbol) → `PriceFlash`.
- Every price widget must subscribe to **one symbol** through `QuoteSelector` (or a per-row `BlocSelector`). Never rebuild a whole list on a tick. Key rows by symbol, never by index.
- `MarketDataRepository` is the single source of prices. Never compute a price elsewhere. Orders read `quoteOf(symbol).ltp` at submit time, inside the lock.

### Persistence

Versioned JSON through `KeyValueStore` (keys: `quotes.ltp.v1`, `feed.config.v1`, `watchlists.v1`, `portfolio.v1`). DTOs **sanitise** on load: drop invalid entries, and fall back to defaults on a corrupt document. If you change a document's shape, bump its `schemaVersion` and key.

## Testing gotchas (these cost hours before)

- In widget tests, create **every fake, repository and cubit inside the test body** (for example in a `pumpPage()` helper), never in `setUp`. Futures and streams created outside the test zone never progress under the fake clock.
- In a cubit or bloc `close()`, **don't await** `StreamSubscription.cancel()`. Use `unawaited(sub.cancel())`, otherwise `close()` hangs in widget tests.
- Register fakes in get_it inside the test body, and add `tearDown(getIt.reset);` to the file.
- To dispose real services in a widget test, use `await tester.runAsync(resetDependencies);`.
- Use `pumpAndSettle()` after interactions. Exception: while a spinner is showing (a ticket submit with no router), use `pump()` instead, or it times out.
- Don't give a row a fixed height unless it's in a hot list; text in the test font is taller than on devices.
- Fakes live in `test/helpers/`: `FakeMarketDataRepository` (`tick`, `setSilently`), `FakePortfolioRepository` and `FakeWatchlistRepository` (both have `failSavesWith` and `saveDelay`).
- For throttle and timer logic, use `fakeAsync` in unit tests.
- macOS has no `timeout` command. If a test might hang, run it in the background and check its log.

## Conventions

- **Lints are strict** (`analysis_options.yaml`): trailing commas, `prefer_final_locals`, `unawaited_futures`, sorted directives, `avoid_print`.
- **Commits** use conventional style (`feat(portfolio): …`, `fix(…)`, `test(…)`, `docs: …`, `refactor(…)`), with a subject line plus a short "why" body. Keep the history clean, with one logical change per commit.
- **Every feature or fix gets tests**: domain logic gets unit tests, blocs get bloc tests, and user-visible flows get widget tests.
- **Platforms:** Xcode isn't installed on the main dev machine, so verify with `flutter build web` / `flutter run -d chrome` or an Android build.
