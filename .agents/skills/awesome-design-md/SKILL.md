---
name: awesome-design-md
description: Reference library of 134 curated DESIGN.md design systems (tokens, palettes, typography, spacing, components, layout rules) from well-known products (Linear, Stripe, Airbnb, Apple, Notion, Vercel, etc.). Use when designing or polishing UI/UX, establishing a visual language, or picking design system inspiration for sargon_app screens/themes.
---

# Awesome DESIGN.md Reference Library

This folder contains 134 curated `DESIGN.md` analyses under [`design-md/`](./design-md/) (indexed in [`README.md`](./README.md)).

## When to Use
- Polishing visual hierarchy, spacing, color tokens, or card/button styling in `lib/theme/` or `lib/component/`.
- Borrowing a proven design language (e.g., `linear`, `stripe`, `airbnb`, `apple`, `notion`, `vercel`, `uber`, `toast`, etc.) while keeping `sargon_app` themeable via `Theme.of(context)`.

## How to Use
1. Browse `design-md/` (or search [`README.md`](./README.md)) to pick 1–2 relevant reference brands.
2. Read only `design-md/<brand>/DESIGN.md` (never load the whole directory).
3. Translate tokens into `lib/theme/` / `lib/component/` rather than hardcoding hex colors inside screens.
