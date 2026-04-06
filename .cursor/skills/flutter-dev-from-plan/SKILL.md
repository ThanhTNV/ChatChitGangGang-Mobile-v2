---
name: flutter-dev-from-plan
description: Loads the latest Flutter implementation context from dated progress logs and the master plan, then implements the next concrete tasks in the repo. Use when the user wants to start or continue building the internal-comm Flutter app from the written plan, execute "what's next" from progress.md, or run a dev session driven by flutter-plan-progress output.
---

# Develop from plan (Flutter)

## Relationship to other project assets

- **Progress logging rules and phase expansion:** [../flutter-plan-progress/SKILL.md](../flutter-plan-progress/SKILL.md) — use the same `output/YYYY-MM-DD/progress.md` paths, template, and checklist behavior when updating progress after coding.
- **Master plan:** `output/flutter-implementation-plan.md`
- **Dart standards:** `.cursor/rules/flutter-architecture.mdc`, `.cursor/rules/flutter-code-quality.mdc`

## Load context (do this before coding)

1. **Latest detailed plan / session state:** Open `output/YYYY-MM-DD/progress.md` for **today** (user’s local calendar date unless they specify otherwise). If missing, use the **newest** existing `output/*/progress.md` by sorting folder names (`YYYY-MM-DD`) lexicographically.
2. **If no progress file exists:** Create `output/YYYY-MM-DD/progress.md` from [../flutter-plan-progress/progress-template.md](../flutter-plan-progress/progress-template.md), set phase to **A**, and copy the **Phase A** numbered list from [../flutter-plan-progress/SKILL.md](../flutter-plan-progress/SKILL.md) into **Today’s objectives** or **Next session** so the first dev session has explicit tasks.
3. **Master plan:** Skim `output/flutter-implementation-plan.md` sections 2–3 (assumptions, folder layout) when touching auth, WS, files, or LiveKit.
4. **Ground truth:** Confirm what is already built under `lib/core/`, `lib/features/`, and `pubspec.yaml` so work does not duplicate or skip dependencies.

## What to implement

1. Take **Next session (concrete)** from the loaded `progress.md`. If empty or stale, derive **1–3** tasks from the current **Phase status** row plus **Phase expansion** in [../flutter-plan-progress/SKILL.md](../flutter-plan-progress/SKILL.md).
2. **Scope:** Implement those tasks in full unless the user’s message narrows scope (e.g. “only OIDC spike”). Stay within **Flutter client** scope from the master plan; use stubs, mocks, or `TODO` for missing backend contracts and record them under **Blockers** in `progress.md`.
3. **Order:** Prefer foundation first (config, auth, HTTP, routing) before chat, files, and LiveKit unless progress explicitly advances a later phase.

## While coding

- Match existing project patterns; add new code under the planned `lib/core/` and `lib/features/` layout when introducing features.
- Do not commit secrets; use `--dart-define` / env placeholders as in the plan.
- After substantive Dart edits, run **`flutter analyze`** from the project root and fix new issues.

## After coding (required)

1. **Update** today’s `output/YYYY-MM-DD/progress.md`: **Completed today**, **Phase status**, **Blockers**, **Next session (concrete)**, **Files / areas touched**, and analyzer result if relevant.
2. If the session opened a **new** calendar day’s file, ensure that day’s folder exists and is the one updated (do not leave progress only in an old date unless the user asked to backfill).

## User message examples

- “Start developing from the plan” → load progress, implement next 1–3 items, update `progress.md`.
- “Continue Flutter app” → same, prefer smallest vertical slice that completes a checklist item.
- “Implement phase B step 1 only” → load progress, do only that step, update progress.

## Anti-patterns

- Starting code without reading **today’s or latest** `progress.md`.
- Writing a plan in chat but **not** updating `output/YYYY-MM-DD/progress.md`.
- Expanding scope into backend, Keycloak, or K8s implementation.
