# Progress — 2026-04-06

## Metadata

| Field | Value |
|-------|-------|
| Date | 2026-04-06 |
| Phase focus | B — Core chat (started) |
| Agent / author | flutter-dev-from-plan |

## Phase status (high level)

| Phase | Status | Notes |
|-------|--------|-------|
| A Foundation | in-progress | Code complete; **manual E2E** (Keycloak + `/v1/me`) still on you |
| B Core chat | in-progress | WS client + Chats UI connect/disconnect + raw frames |
| C Files | not-started | |
| D LiveKit | not-started | |
| E Polish | not-started | |

## Keycloak / API alignment (from `docs/`)

| Topic | Source | Action for Flutter |
|--------|--------|---------------------|
| WebSocket | `docs/keycloak-flutter.md` | `GET /v1/ws?access_token=<token>` → implemented as `ws(s)://host/v1/ws?access_token=` |
| REST | `docs/keycloak-flutter.md` | `GET /v1/me` (existing) |

## Today’s objectives

1. ~~Phase B prep: `lib/core/ws/` + connect with token query~~
2. **Manual E2E:** login + **Refresh profile** + **Chats → Connect** vs running API (WS may 404 until backend ready).
3. Next: channel list REST/WS contract, message models, composer.

## Phase A — detailed plan (ordered)

1.–8. Done in code. **9. E2E** — manual.

## Phase B — next slices

1. ~~WS module + URI builder~~
2. Channel list + conversation UI; message DTOs + ordering
3. Composer + optimistic send; reconnect sync / catch-up if API defines it

## Completed today

- [x] **`web_socket_channel`** dependency.
- [x] **`lib/core/ws/chat_ws_uri.dart`** — `http`/`https` base → `ws`/`wss` + `/v1/ws` + `access_token` query.
- [x] **`lib/core/ws/chat_socket_client.dart`** — connect, disconnect, broadcast **status** + **messages**, exponential backoff reconnect (capped).
- [x] **`chatSocketClientProvider`** with `ref.onDispose(dispose)`.
- [x] **`ChatsPage`** — Connect / Disconnect, status line, last raw frame preview.
- [x] **Router** wired to `ChatsPage`; removed chats placeholder from `shell_pages.dart`.
- [x] **README** — WS path note for `WS_BASE_URL`.
- [x] **`flutter analyze` / `flutter test`:** pass.

## Blockers / decisions needed

- Confirm Go API serves **`ws(s)://<host>/v1/ws`** (or add `WS_PATH` define if path differs).
- **Manual E2E** Phase A: Keycloak + `KEYCLOAK_ISSUER` + **Refresh profile**.
- Optional: **Keycloak end-session** logout — not implemented.
- **Web OIDC:** `flutter_appauth` is unimplemented on web — fixed with **browser PKCE + token exchange** (`oidc_web_login_web.dart`). Use **`http(s)` `OAUTH_REDIRECT`** and register it in Keycloak; **`main`** calls **`completeOidcRedirectIfPresent()`** before **`restoreOnLaunch()`**.

## Next session (concrete)

1. **Manual:** sign in → **Settings /v1/me** → **Chats Connect**; note HTTP code or WS close reason if failing.
2. Add **channel list** (REST `GET /v1/channels` or agreed path) + navigate to a **thread** placeholder.
3. Parse **first WS event type** (e.g. `message.created`) into a typed model; ignore unknown types.

## Files / areas touched

- `pubspec.yaml`
- `lib/core/providers.dart`
- `lib/core/ws/chat_ws_uri.dart`, `lib/core/ws/chat_socket_client.dart`
- `lib/features/chat/presentation/chats_page.dart`
- `lib/app/router.dart`
- `lib/features/shell/shell_pages.dart`
- `README.md`

## Commands run (if relevant)

```text
flutter pub get
flutter analyze   # No issues found
flutter test      # All tests passed
```
