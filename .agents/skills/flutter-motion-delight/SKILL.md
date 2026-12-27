---
name: flutter-motion-delight
description: Enforces tactile micro-interactions, smooth state morphing, scroll choreography, Hero transitions, and Rive/vector motion in Flutter. Use when polishing UI, adding animations, building onboarding, or designing interactive flows.
---

# Flutter Motion & Micro-Interaction Rules

Make every state change feel continuous and physical. Nothing should abruptly pop in or out of existence.

## Smooth State Transitions (No Abrupt Pops)
- **Morph between states:** Wrap changing UI states (loading → content, empty → populated, icon toggles, dynamic counters) in `AnimatedSwitcher` (with explicit `ValueKey`s) or `AnimatedSize` so layout changes flow smoothly.
- **Avoid jarring list mutations:** When inserting or removing items interactively (e.g., cart items, tasks, notifications), use `SliverAnimatedList` / `AnimatedList` or animate height + fade rather than snapping the list instantly.
- **Staggered entrances (subtle & fast):** For initial list or grid reveals, stagger only the first visible items (30–50ms offset, 250–350ms total duration) with a slight vertical slide (12–20px) + fade. Never delay user interaction while an entrance plays.

## Tactile Micro-Interactions
- **Press feedback:** For primary cards, chips, and custom buttons, combine `InkWell`/`InkResponse` with a subtle scale-down on press (`0.96`–`0.98` via `AnimatedScale`, ~100ms) so elements feel physically pressable.
- **Scroll-driven choreography:** Use `SliverAppBar.medium` or `SliverAppBar.large` for collapsing headers, and subtly collapse/expand `FloatingActionButton.extended` or bottom bars on scroll direction changes.
- **Adaptive refresh & feedback:** Use `RefreshIndicator.adaptive` for pull-to-refresh and floating, rounded `SnackBar`s (`SnackBarBehavior.floating`) that clear bottom navigation bars.

## Continuity & Navigation
- **Meaningful `Hero` transitions:** Connect list thumbnails/cards to detail headers using `Hero`. When animating text or complex cards, provide a `flightShuttleBuilder` or wrap in `Material(type: MaterialType.transparency)` to prevent yellow-underline or overflow glitches mid-flight.
- **Container & Shared-Axis feel:** Prefer spatial transitions (zoom/fade-through for tab switches, slide/shared-axis for steppers and onboarding) over generic default fades.

## Rich Media & Empty States
- **Interactive vectors over GIFs:** For empty states, onboarding, and success confirmations (e.g., payment sent, match saved), prefer lightweight **Rive** state machines (or Lottie for simple loops) over heavy GIFs or static placeholders.
- **Actionable empty states:** Never leave a blank screen with "No data". Pair a subtle visual/icon with concise copy and a clear primary CTA.

## Reduced Motion & Restraint
- **Respect OS accessibility:** Always check `MediaQuery.disableAnimationsOf(context)`. When true, replace slides, scales, and staggers with instant cuts or minimal cross-fades.
- **Motion has a job:** Every animation must clarify spatial hierarchy, confirm an action, or mask latency. Never animate decorative elements continuously on screens where the user is trying to read or focus.
