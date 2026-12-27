---
name: flutter-design-director
description: Acts as a Flutter/Material 3 design director to eliminate generic AI slop, enforce visual hierarchy, prefer modern M3 widgets, and run structured design passes (critique, distill, polish, harden, bolder/quieter). Use when reviewing, refining, or elevating Flutter UI screens and components.
---

# Flutter Design Director (Anti-Slop & Iteration Modes)

Design interfaces that look intentionally crafted by a senior product designer—not like a default Flutter template or generic AI output.

## Anti-AI-Slop Guardrails (Flutter / Material 3)
- **No nested cards:** Never put a `Card` inside a `Card` or stack bordered containers endlessly. Separate groups using whitespace (`SizedBox` on an 8px rhythm) and M3 tonal surfaces (`surface` → `surfaceContainerLow` → `surfaceContainerHigh`).
- **Break the "default Flutter" look:**
  - Never use default `Colors.deepPurple` seeds or generic purple-blue gradients.
  - Avoid bare `ListTile`s for primary content feeds; compose custom rows with clear typographic hierarchy and breathing room.
  - Prefer crisp icon sets (`lucide_icons_flutter` or `phosphor_flutter` if in `pubspec.yaml`) over default heavy `Icons.*` when crafting modern UIs.
- **Strict action hierarchy:** At most **one** primary `FilledButton` per screen or modal. Demote secondary actions to `FilledButton.tonal`, `OutlinedButton`, or `TextButton`.
- **No decorative clutter:** Do not add "icon inside a rounded colored square" above every heading, unnecessary stat badges, or filler subtitles (e.g., *"Manage your preferences easily"*). Every pixel must earn its place.
- **Intentional spacing & alignment:** Stick to an 8dp spacing grid (4, 8, 12, 16, 24, 32). Align text baselines and leading edges cleanly across sections.

## Modern M3 Widget & Ecosystem Preferences
- **Prefer modern SDK widgets:**
  - Navigation: `NavigationBar` (mobile) / `NavigationRail` (tablet), `SliverAppBar.medium` or `.large`.
  - Controls & overlays: `SegmentedButton` (over legacy tabs/radios), `SearchAnchor.bar`, `CarouselView`, `MenuAnchor`, and `showModalBottomSheet` with `showDragHandle: true` and `useSafeArea: true`.
- **Ecosystem upgrades (use when present in `pubspec.yaml`, or suggest when relevant):**
  - Icons: `lucide_icons_flutter` or `phosphor_flutter`
  - Theming: `flex_color_scheme` (for refined tonal surface blends)
  - Declarative motion: `flutter_animate`
  - Skeletons: `skeletonizer` (avoids duplicating widget trees for shimmers)
  - Adaptive sheets: `wolt_modal_sheet` (multi-page sheets on mobile, dialogs on tablet)

## Design Review & Iteration Modes
When the user invokes one of these modes (or asks to improve a screen), execute it systematically:

- **`critique`**: Do not edit code yet. Evaluate visual hierarchy, scannability, tap ergonomics, and AI-slop smells. Return a concise prioritized list of what hurts the UX most and why.
- **`distill`**: Remove visual noise—cut redundant dividers, nested borders, filler copy, and low-value elements until only the core user task remains.
- **`polish`**: Tighten alignment, 8dp spacing rhythm, typography contrast, tonal surface layering, and micro-copy without changing the overall layout structure.
- **`bolder` / `quieter`**: Shift visual energy up (stronger display typography, higher tonal contrast, bolder focal element) or down (more whitespace, calmer surfaces, subtler accents) while staying strictly within `ColorScheme` tokens.
- **`harden`**: Stress-test the screen against real-world edge cases: 200% system font scale, 320px narrow screens, tablet widths, ultra-long strings, 0-item empty states, offline/error states, and dark mode contrast.
