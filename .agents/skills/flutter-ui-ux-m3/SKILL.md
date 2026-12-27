---
name: flutter-ui-ux-m3
description: Enforces modern 2026 Flutter UI/UX with Material 3 tokens, anti-legacy API guardrails, Android Predictive Back, edge-to-edge layouts, spring physics animations, skeleton loaders, haptics, and accessibility. Use when designing or building Flutter screens and components.
---

# Flutter Material 3 & Fluid UX Rules

Build interfaces that feel tactile, responsive, and native across phones, foldables, and tablets.

## Anti-Legacy Guardrails (Flutter 3.27+ / 2026)
- **Never use deprecated APIs:**
  - Use `Color.withValues(alpha: ...)` — NEVER `.withOpacity()`.
  - Use `WidgetStateProperty` / `WidgetState` — NEVER `MaterialStateProperty` / `MaterialState`.
  - Use `ColorScheme.surface` and `surfaceContainer*` — NEVER `background`, `onBackground`, or `surfaceVariant`.
  - Use M3 `TextTheme` roles (`display*`, `headline*`, `title*`, `body*`, `label*`) — NEVER `headline6`, `bodyText1`, or `subtitle1`.
- **Android Predictive Back:** Configure `PredictiveBackPageTransitionsBuilder()` in `ThemeData.pageTransitionsTheme` for Android so system back gestures animate natively.

## Material 3 Design System
- **Zero hardcoded colors or typography:** Always pull from `Theme.of(context).colorScheme` (e.g., `surfaceContainerLow`, `onSurfaceVariant`, `primaryContainer`) and `Theme.of(context).textTheme`. Never hardcode hex colors or raw `TextStyle(fontSize: ...)` unless defining a theme token.
- **Use M3 surface hierarchy:** Express elevation and grouping through tonal surface roles (`surface`, `surfaceContainerLowest` → `surfaceContainerHighest`) rather than heavy drop shadows.
- **Support Dark Mode automatically:** Every screen and custom widget must look intentional in both light and dark `ColorScheme`s without manual brightness hacks.

## Edge-to-Edge & Adaptive Layouts
- **Full Edge-to-Edge:** Draw behind system status and navigation bars. Never clip content behind system bars; respect `MediaQuery.paddingOf(context)` or use `SafeArea` only where interactive/readable content needs clearance.
- **Scrollable bottom clearance:** Add `MediaQuery.paddingOf(context).bottom` to the bottom `padding` of `ListView` / `CustomScrollView` so the last item scrolls cleanly above the gesture bar.
- **Keyboard handling:** Handle IME insets cleanly with `MediaQuery.viewInsetsOf(context).bottom` so inputs and primary CTAs remain reachable when the keyboard opens.
- **Responsive breakpoints:** Avoid fixed pixel widths that overflow on small screens (320px) or stretch awkwardly on tablets. Use `ConstrainedBox`, `Expanded`/`Flexible`, and `LayoutBuilder` for adaptive layouts.

## Motion, Physics & Perceived Speed
- **Interruptible spring physics:** Prefer physics-based motion (`SpringSimulation` / `Curves.easeOutCubic` or M3 emphasized easing `Curves.easeInOutCubicEmphasized`) over rigid linear curves. Transitions must feel fast (150–300ms for micro-interactions, 300–450ms for screen/container transforms).
- **Skeletons over spinners:** Never show a centered `CircularProgressIndicator` for initial content loads. Render layout-matched skeleton placeholders (shimmer) that mirror the final geometry.
- **Tactile feedback (Haptics):** Trigger subtle `HapticFeedback.selectionClick()` on tab switches/toggles/pickers, `HapticFeedback.lightImpact()` on primary actions, and `HapticFeedback.heavyImpact()` only on destructive confirmations or errors.

## Accessibility & Ergonomics
- **Touch targets:** Every interactive element must have at least a `48x48` logical pixel hit area (`kMinInteractiveDimension`).
- **Text scaling resilience:** Layouts must not overflow (`RenderFlex overflowed`) when system text scale is increased up to 200%. Use `Flexible`/`Expanded` around text in `Row`s and allow wrapping (`maxLines` + `TextOverflow.ellipsis` only where truncation is intentional).
- **Semantics:** Provide `Semantics(label: ...)` or `tooltip` on all icon-only buttons and custom gesture detectors.
