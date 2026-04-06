# Flutter implementation plan (client-only)

**System context:** Internal comm stack — Keycloak (OIDC), Golang Chat Service (WebSocket + Redis + Postgres), MinIO (presigned uploads), LiveKit (WebRTC), Kubernetes deployment. This document covers **only the Flutter mobile app**.

**Purpose:** Day-by-day / phase reference for implementation and for agent skills that track progress against the plan.

---

## 1. Scope and principles

| Area | Flutter responsibility |
|------|-------------------------|
| Auth | OIDC authorization code + PKCE, token storage, refresh, attach `Authorization: Bearer` / WS auth (as backend defines) |
| Chat | Persistent WebSocket, channels/rooms, send/receive text, mentions, optimistic UI, reconnect/backoff |
| Files | Request presigned URL from your API, upload to MinIO, send message with attachment keys + metadata |
| Calls | Obtain LiveKit token from Chat (or dedicated) API, join room with `livekit_client`, UI for 1:1 and group |
| Cross-cutting | Theming, a11y, logging, flavors (dev/staging/prod), error/retry UX |

**Out of scope here:** Golang services, Keycloak server config, K8s, React/Blazor admin (except API contracts the app consumes).

---

## 2. Assumptions (align with backend before coding)

- **OIDC:** Public client (PKCE), redirect URIs registered for Android/iOS.
- **API base URL** and **WebSocket URL** configurable per flavor (`--dart-define` or non-committed env).
- **Chat WS:** Single documented auth method (header, first message, or query param).
- **REST:** JSON; messages include `id`, `channelId`, `authorId`, `body`, `attachments[]`, `createdAt`, etc.
- **LiveKit:** Server URL + short-lived access token from backend; room name tied to chat room/channel.
- **MinIO:** Client uploads only via presigned URL; chat references **object keys** in message payload.

---

## 3. Recommended app structure

```text
lib/
  core/
    config/          # AppConfig from dart-define
    network/         # Dio + interceptors (JWT refresh)
    ws/              # WebSocket client, reconnect policy
    auth/            # Token storage (flutter_secure_storage), OIDC wrapper
    logging/
  features/
    auth/            # login, logout, session
    chat/            # channel list, thread, composer, mentions
    attachments/     # pick file → presign → upload → build attachment DTO
    calls/           # LiveKit room, call controls (livekit_client)
  app.dart           # MaterialApp, theme, router
```

**Rules:** Feature-first modules; domain models without widgets; repositories own HTTP/WS only.

---

## 4. Dependencies (initial set — refine after spike)

| Concern | Packages (examples) |
|---------|---------------------|
| HTTP | `dio` |
| Auth | `flutter_appauth` or `openid_client` (PKCE) |
| Secure storage | `flutter_secure_storage` |
| Routing | `go_router` |
| State | One family: Riverpod **or** Bloc (team pick) |
| Models | `freezed` + `json_serializable` (optional) |
| WebSocket | `web_socket_channel` + custom reconnect |
| Files | `file_picker`, `mime`, `path` |
| Calls | `livekit_client` (+ `livekit_components` optional) |
| Push (Phase E) | `firebase_messaging` or chosen provider |

---

## 5. Phased plan

### Phase A — Foundation (parallel to infra + Keycloak)

**Goal:** Runnable app with secure login and API plumbing.

1. Flavors: `dev` / `staging` / `prod`; `AppConfig` (issuer, client id, API host, WS host, LiveKit URL placeholder).
2. OIDC: auth code + PKCE; secure storage; cold-start session restore.
3. HTTP client: base URL, `Authorization`, 401 → refresh, structured errors.
4. Navigation: login gate → shell (Chats, Calls placeholder, Settings).
5. Spike: E2E login against Keycloak dev realm.

**Milestone:** Login/logout; authenticated GET to profile/health succeeds.

---

### Phase B — Core chat

**Goal:** Real-time messaging; UI feels responsive; same-region backend targets &lt;100 ms.

1. WebSocket service: connect after login; heartbeat; exponential backoff; resubscribe after reconnect; optional REST catch-up for missed messages.
2. Models: Message, Channel, User, WS envelope (`message.created`, typing, etc. — match Golang).
3. UI: channel list → conversation; virtualized list with stable keys; load older if API supports.
4. Composer: send; optimistic send + failure retry; clear disconnected state.
5. Mentions: `@` + user search or member list; `Text.rich` or equivalent.

**Milestone:** Many users exchange messages; reconnect stable.

---

### Phase C — Files and mentions in messages

**Goal:** MinIO via presigned URL; keys in message JSON.

1. Presign client: `POST /attachments/presign` → URL + headers/fields.
2. Pipeline: pick → presign → upload (progress) → `attachments: [{ key, name, size, contentType }]`.
3. Send path: include attachments in WS or REST (per design).
4. Display: thumbnails; open/download via presigned GET if provided.

**Milestone:** Cross-client file send and view.

---

### Phase D — Voice and video

**Goal:** Calls from chat room; media latency depends on region + LiveKit (&lt;300 ms target).

1. Token: `POST /rooms/{id}/livekit-token` (or equivalent) → JWT + room.
2. LiveKit: `Room.connect`; permissions; basic grid/speaker UI.
3. 1:1 and group: room naming per backend; join/leave handling.
4. Screen share: after baseline.

**Milestone:** Two+ devices audio/video in same room.

---

### Phase E — Polish and production

1. Push: device token registration; foreground/background handling.
2. Read receipts / presence: UI + WS (if backend exposes).
3. Search: UI wired to server or local strategy.
4. Performance: image cache, list virtualization, no heavy work in `build()`.
5. Testing: unit (parsers, WS state), widget (composer, list), integration vs staging.
6. Release: signing, R8, store metadata; optional cert pinning.

**Milestone:** Staging sign-off; soak test without critical crashes.

---

## 6. Suggested timeline (one experienced Flutter dev)

| Phase | Duration (indicative) |
|-------|------------------------|
| A Foundation | 1.5–2.5 weeks |
| B Chat | 3–4 weeks |
| C Files | 1.5–2 weeks |
| D LiveKit | 2–3 weeks |
| E Polish | 2–3 weeks (overlap) |

**Total:** ~10–14 weeks with stable API contracts; buffer for OIDC/WS schema changes.

---

## 7. Risks and mitigation (Flutter)

| Risk | Mitigation |
|------|------------|
| OIDC / deep links Android+iOS | Early spike; fixed scheme; test release builds |
| Token refresh while WS up | Reconnect WS or backend “reauth” contract |
| Background / OS killing WS | UX for reconnect; sync on resume |
| Large uploads on mobile data | Max size, cancel, Wi‑Fi hint |
| Strict NAT / corporate networks | LiveKit TURN; user-visible failure state |
| E2EE | Separate epic; product + LiveKit E2EE decision |

---

## 8. Definition of done (Flutter)

- [ ] Keycloak PKCE login; secure tokens; logout per policy.
- [ ] Chat over WS with reconnect; messages match backend model.
- [ ] Attachments via presign + MinIO upload; keys in messages.
- [ ] LiveKit calls from room with backend-issued tokens.
- [ ] `flutter analyze` clean (per project rules); core tests green.
- [ ] Manual script executed for multi-user scenario when backend is ready.

---

## 9. Progress checklist (for agents / daily standup)

Copy or tick in issues:

- [ ] Phase A: flavors + config
- [ ] Phase A: OIDC login + storage
- [ ] Phase A: Dio + auth interceptor + refresh
- [ ] Phase A: router + auth gate
- [ ] Phase B: WS client + reconnect
- [ ] Phase B: message/channel models
- [ ] Phase B: channel list + conversation UI
- [ ] Phase B: composer + optimistic send
- [ ] Phase B: mentions
- [ ] Phase C: presign API + upload
- [ ] Phase C: attachment message payload + display
- [ ] Phase D: LiveKit token API integration
- [ ] Phase D: audio/video UI + group room
- [ ] Phase E: push (if in scope)
- [ ] Phase E: read receipts / presence (if in scope)
- [ ] Phase E: tests + release build

---

*Last aligned with system design: internal comm (Flutter + Keycloak + Golang WS + Redis + Postgres + MinIO + LiveKit + K8s).*
