---
name: flutter-performance-riverpod
description: Enforces 120 Hz Flutter performance, Riverpod 3 codegen standards, surgical rebuilds, optimistic UI, list optimization, and main-thread hygiene. Use when writing or refactoring Flutter widgets, providers, lists, or async flows.
---

# Flutter Performance & Riverpod 3 Rules

Target 120 Hz (8.3 ms frame budget) on mid-range Android and iOS devices. Keep the UI thread strictly for layout, paint, and compositing.

## Riverpod 3 & Modern Dart Standards
- **Use `@riverpod` codegen (`riverpod_annotation`)** with `Notifier` / `AsyncNotifier` and unified `Ref` (never use legacy generated `*ProviderRef` types).
- **Never use legacy providers:** Do not generate `StateNotifierProvider`, `ChangeNotifierProvider`, or `StateProvider` from `riverpod/legacy.dart`.
- **`autoDispose` is default with `@riverpod`:** Only annotate `@Riverpod(keepAlive: true)` explicitly for app-wide or cached state.
- **Use `.select()` aggressively:** Never `ref.watch(provider)` on a large state object if the widget only needs one field. Always narrow with `ref.watch(provider.select((s) => s.field))`.
- **Push `Consumer` down the tree:** Wrap only the smallest leaf widget that depends on reactive state. Do not make entire `Scaffold` or screen widgets `ConsumerWidget` if only a button or counter changes.
- **Never call `ref.watch` inside callbacks** (`onPressed`, `initState`, etc.). Always use `ref.read`.
- **Handle `AsyncValue` cleanly:** Keep previous data visible during reloads (`skipLoadingOnReload: true`) instead of flashing a full-screen loader.
- **Optimistic UI for mutations:** For user-initiated actions (likes, toggles, saves, deletes), update local Riverpod state immediately before awaiting the API call, and roll back cleanly with a `SnackBar` on error.

## Widget Tree & Impeller Rendering
- **Default to `const`:** Use `const` constructors and `const` widget instances everywhere possible.
- **Split widgets into `StatelessWidget` classes**, not helper methods (`Widget _buildHeader()`), so Flutter can optimize element reuse and `const` caching.
- **Avoid `Opacity` widget for animations:** Use `FadeTransition` or `AnimatedOpacity` (or `Color.withValues(alpha: ...)` for static colors) to avoid expensive `saveLayer` calls.
- **Use `RepaintBoundary` selectively:** Under Impeller, only wrap continuously animating subtrees or heavy `CustomPainter`s; verify impact in Flutter DevTools instead of wrapping blindly.
- **No heavy work in `build()`:** Never sort lists, parse JSON, or allocate controllers inside `build()`. Move heavy computation or JSON parsing off the UI thread using `Isolate.run()`.

## Lists & Media
- **Always use lazy builders:** Use `ListView.builder`, `GridView.builder`, or `SliverList.builder` for dynamic lists. Never use `Column` inside `SingleChildScrollView` for long or unbounded lists.
- **Provide `itemExtent` or `prototypeItem`** whenever list items share a fixed height to skip layout measurement passes.
- **Downsample images:** Always set `cacheWidth` / `cacheHeight` (or `memCacheWidth` / `memCacheHeight` with `cached_network_image`) scaled to the rendered widget size * `devicePixelRatio`. Never decode full-resolution photos for thumbnails.
- **Prevent layout shifts:** Always give network images an explicit `AspectRatio`, `width`, or `height` so content does not jump when images load.
