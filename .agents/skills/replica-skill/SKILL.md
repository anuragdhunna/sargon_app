---
name: replica-skill
description: >-
  Master suite of eleven skills that clone any app clean-room style: reverse-engineer it (replica-recon),
  plan architecture (replica-architect), build design tokens (replica-design), implement
  UI (replica-build), wire backend (replica-backend), test (replica-test), compare parity (replica-diff),
  find user complaints & competitive edge (replica-entrepreneur), rebrand (replica-brand),
  prepare store launch (replica-launch), and deploy (replica-deploy). Use when the user says
  "replica", "replica-skill", "clone this app", "reverse engineer", "rebuild app", or wants to clone or replicate an application.
---

# The Replica Skill Suite

A complete suite of eleven skills that clone any app clean-room style: reverse-engineer it, rebuild it, test it for bugs, rebrand it, and fix what its users hate so you have a distinct product you can sell.

**Core Principle:** Rebuilds what an app does, never what it owns. Clean-room style: features and UX flows, not code, logos, copy, or copyrighted assets.

## The 11 Skills & Pipeline Sequence

Run them in order. Each skill reads what previous skills wrote inside the project's `replica/` directory:

```
replica-recon -> replica-architect -> replica-design -> replica-build -> replica-backend -> replica-test -> replica-diff -> replica-entrepreneur -> replica-brand -> replica-launch -> replica-deploy
```

| Skill / Command | Focus | Key Output |
|---|---|---|
| `replica-recon` | Reverse-engineer screens, flows, components, data model | `replica/recon.md`, `replica/features.csv` |
| `replica-architect` | Stack selection, SQL schema, route list, vertical slice ordering | `replica/architecture.md` |
| `replica-design` | Design tokens, colours, type, spacing, component specs | `replica/design/tokens.json` |
| `replica-build` | Screen-by-screen clean-room UI implementation | Frontend code |
| `replica-backend` | Auth, database, Stripe payments, transactional email, integrations | Backend services & migrations |
| `replica-test` | QA click-throughs, Playwright E2E tests, bug triage | `replica/test-plan.md`, `replica/bug-report.md` |
| `replica-diff` | Parity scoring & visual layout diff (ignoring color) | Parity report & diffs |
| `replica-entrepreneur` | User review analysis, pain points, competitive edge & positioning | `replica/entrepreneur.md` |
| `replica-brand` | Originality checks, naming, voice, sweep out legacy references | Brand assets & sweep report |
| `replica-launch` | Landing page copy, store metadata, App Store / Play listing | Listing JSON & copy |
| `replica-deploy` | Preflight checks, DNS, env vars, live hosting & mobile builds | Live deployment |

## Bundled Python Utility Tools

All tools use standard Python 3.8+ libraries with zero pip dependencies:

1. `replica-diff/imgdiff.py`: Layout diff tool comparing screenshots while ignoring color changes.
2. `replica-diff/parity.py`: Calculates weighted parity score against `replica/features.csv`.
3. `replica-entrepreneur/reviews.py`: Aggregates, ranks, and links user review complaints.
4. `replica-design/contrast.py`: WCAG contrast ratio verification across tokens.
5. `replica-brand/sweep.py`: Scans codebase to ensure no legacy brand names, domains, or assets linger.
6. `replica-launch/listing.py`: Lints App Store & Google Play metadata limits and copycat rules.
