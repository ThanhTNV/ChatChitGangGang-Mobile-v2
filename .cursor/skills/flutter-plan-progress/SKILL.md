---
name: flutter-plan-progress
description: Drives Flutter development against output/flutter-implementation-plan.md by expanding phases into actionable tasks, deciding what to do next, and maintaining dated progress logs under output/YYYY-MM-DD/. Use when starting or continuing Flutter work on this internal-comm app, when the user asks for a daily plan, phase breakdown, or progress update, or when syncing implementation with the written plan.
---

# Flutter plan and progress workflow

## Canonical sources

- **Master plan:** `output/flutter-implementation-plan.md` — read this first every session; it defines scope, phases A–E, assumptions, and the checklist in section 9.
- **Project rules:** `.cursor/rules/flutter-architecture.mdc`, `.cursor/rules/flutter-code-quality.mdc` — follow when editing Dart.

## Progress file location (required)

- Store **all** progress logs under: `output/YYYY-MM-DD/` using **ISO 8601 date** (example: `output/2026-04-06/`).
- Primary file name: **`progress.md`** (full path: `output/YYYY-MM-DD/progress.md`).
- **New calendar day:** create the folder if missing and initialize `progress.md` from [progress-template.md](progress-template.md) (replace `{{DATE}}` with that folder’s date).
- **Same day, multiple sessions:** append or edit the same day’s `progress.md`; do not create duplicate dated folders for the same date.

Use the **user’s current local calendar date** for `YYYY-MM-DD` unless they specify another date.

## Session workflow

1. **Read** `output/flutter-implementation-plan.md` (at least sections 3–5, 8–9).
2. **Load progress:** open `output/YYYY-MM-DD/progress.md` for **today**. If it does not exist, find the **latest** existing `output/*/progress.md` by comparing folder names lexicographically (newest `YYYY-MM-DD` wins), or start fresh from the template if none exist.
3. **Infer current phase** from progress + codebase (which features exist under `lib/features/`, `lib/core/`).
4. **Produce for the user:**
   - Current phase name and goal (one line).
   - **Detailed plan for that phase** — numbered substasks (see “Phase expansion” below); each subtask small enough for one focused implementation pass.
   - **What to do next** — exactly **1–3** concrete next actions (specific files, packages, or API spikes).
5. **Implement** only what the user asked for in the message; stay within Flutter scope from the master plan.
6. **Update** today’s `output/YYYY-MM-DD/progress.md`: mark completed items, list blockers, write “Next session (concrete)”, and note paths changed. Run `flutter analyze` when Dart changed; record result if not clean.

## Phase expansion (detailed breakdown)

Use this to expand the master plan into day-sized work. Adjust labels if the repo already completed steps.

### Phase A — Foundation

1. Add `dev` / `staging` / `prod` entrypoints (flavors) and document run commands.
2. `AppConfig` from `--dart-define` (issuer, client id, API base, WS URL, LiveKit URL placeholder).
3. Dependency choices: add `dio`, secure storage, router, state library; run `flutter pub get`.
4. OIDC spike: login redirect, code exchange, PKCE; store tokens securely.
5. Session restore on cold start; logout clears storage.
6. Dio interceptor: attach access token; on 401 refresh (or force re-login per contract).
7. `go_router` (or chosen) auth redirect: unauthenticated → login; authenticated → shell.
8. Shell UI: placeholders for Chats, Calls, Settings.
9. Verify against Keycloak dev realm or mock until backend exists.

### Phase B — Core chat

1. WS client module: connect, disconnect, reconnect with backoff; document auth handshake.
2. Message/channel/user models + JSON (de)serialization aligned with backend contract.
3. In-memory or repository cache for messages; ordering and deduplication by `id`.
4. Channel list screen; conversation screen; loading/error states.
5. Composer: send pipeline; optimistic UI; failed send retry.
6. Disconnect banner / reconnect sync (REST catch-up if API available).
7. Mentions: detect `@`, member resolution UI, rich text rendering.

### Phase C — Files

1. Presign API method; request/response models.
2. File pick → presign → upload (show progress); error handling.
3. Attachments array on send message; display thumbnails / open file flow.
4. Presigned GET for download/preview if backend provides.

### Phase D — Voice and video

1. Backend token endpoint integration; room name from channel/chat contract.
2. `livekit_client`: connect, publish mic/camera, subscribe remote participants.
3. Call UI from chat room entry point; leave room cleanup.
4. Group vs 1:1 behavior per backend; screen share later if scoped.

### Phase E — Polish

1. Push notifications (if in scope); deep link handling.
2. Read receipts / presence UI when events exist.
3. Search UI; performance passes (lists, images).
4. Tests and release hygiene per master plan section 8.

## Output format (when the user asks for a plan only)

Use this structure in the reply:

```markdown
## Current phase
...

## Detailed plan (this phase)
1. ...
2. ...

## What to do next
1. ...
2. ...

## Progress file
Will update: `output/YYYY-MM-DD/progress.md`
```

## Blockers

If backend contracts (OIDC client, WS auth, REST paths) are unknown, record **Blockers** in `progress.md` and implement **stubs**, `TODO` with ticket reference, or mock servers — do not invent production URLs or secrets.

## Additional resources

- Daily file skeleton: [progress-template.md](progress-template.md)
