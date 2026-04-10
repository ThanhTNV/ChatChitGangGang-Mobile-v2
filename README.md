# chatchitganggang_mobile

Internal comm **Flutter** client: **Keycloak OIDC**, **REST** (`dio`), **WebSocket** (`web_socket_channel`), **Riverpod** + **go_router**. LiveKit is planned (Phase D).

**Docs**

| Doc | Purpose |
|-----|---------|
| [`output/flutter-implementation-plan.md`](output/flutter-implementation-plan.md) | Phases, scope, checklist |
| [`docs/api-integration-guide.md`](docs/api-integration-guide.md) | Server-v2 REST/WS, ingress `/api`, Keycloak **`/oauth/realms/...`** issuer |
| [`docs/keycloak-flutter.md`](docs/keycloak-flutter.md) | Mobile OIDC, API env (`KEYCLOAK_*`), token claims |
| [`docs/keycloak-browser.md`](docs/keycloak-browser.md) | Web OIDC, **Web origins** / CORS, troubleshooting (`DioException` on web) |

## What the app does today

- **Auth:** Native (Android/iOS) uses **`flutter_appauth`** (PKCE). **Web** uses a full-page redirect + PKCE + token exchange (`lib/features/auth/data/oidc_web_login_web.dart`); **`main`** calls **`completeOidcRedirectIfPresent()`** before session restore.
- **Navigation:** Login → shell with **Chats**, **Calls** (placeholder), **Settings**.
- **Settings:** **GET `/v1/me`** via **Refresh profile**; shows config bases; **Sign out**.
- **Chats:** Connect / Disconnect to **`{WS_BASE_URL}/v1/ws?access_token=…`**; status + last raw WS frame (Phase B slice; channel list and typed events not done yet).

## API server (backend)

REST (`/v1/me`, `/v1/channels`, …), WebSocket (`/v1/ws`), and Keycloak validation live in **[ChatChitGangGang-Server-v2](https://github.com/ThanhTNV/ChatChitGangGang-Server-v2)**.

Point this app at your running API with **`API_BASE_URL`**, **`WS_BASE_URL`**, and **`OAUTH_ISSUER`** (`--dart-define`). Match **`KEYCLOAK_ISSUER`** / **`KEYCLOAK_AUDIENCE`** on the server to the JWT **`iss`** and **`aud`** / **`azp`** (see `docs/keycloak-flutter.md`).

## Keycloak: configure the OIDC client

Use the **Admin Console** (e.g. `http://localhost:8090` with local Docker). Below matches **authorization code + PKCE** for a **public** client.

1. **Realm** — Create or select one (e.g. `internal-comm`).
2. **Clients → Create client** — Type: OpenID Connect. **Client ID:** same as **`OAUTH_CLIENT_ID`** (app default: **`internal-comm-api`** unless you override with `--dart-define`).
3. **Public client** — **Client authentication** OFF. Enable **Standard flow**. Keep **Direct access grants** OFF for production mobile/web unless you need dev-only password grant.
4. **PKCE** — App uses **S256** (`lib/features/auth/data/oidc_pkce.dart`). Ensure the client allows PKCE for the code flow.
5. **Valid redirect URIs** — Must match **`OAUTH_REDIRECT`** exactly.
   - **Android/iOS:** e.g. `com.example.chatchitganggang_mobile://oauthredirect` (default in `AppConfig`; align Android manifest / iOS URL types if you change it).
   - **Web:** must be **`http://…` or `https://…`**, e.g. `http://localhost:8081/oauthredirect` (see Web section below).
6. **Web origins**
   - **Flutter web:** **Required.** The browser loads OpenID discovery and exchanges the code at the token endpoint via **`XMLHttpRequest`** (Dio). Add your app **origin** only (scheme + host + port, no path), e.g. `http://localhost:8081`. **`localhost` vs `127.0.0.1` are different** — use the origin that matches the address bar. If sign-in fails with `DioException [connection error]` on web, see **`docs/keycloak-browser.md`** → *Troubleshooting*.
   - **Native-only builds:** Web origins are usually unused.
7. **Scopes** — `openid`, `profile`, `email` (see `docs/keycloak-flutter.md`).

**Issuer alignment**

- **`OAUTH_ISSUER`** in Flutter must equal the JWT **`iss`** claim, which must match the API’s **`KEYCLOAK_ISSUER`**.
- With **Server-v2 Docker Compose** and Keycloak behind an **`/oauth`** prefix, the issuer often looks like **`http://localhost:8090/oauth/realms/your-realm`** (or **`https://<host>/oauth/realms/...`** behind ingress) — not the bare **`/realms/...`** path. See **`docs/api-integration-guide.md`** §2.
- **Android emulator** to host machine: often **`http://10.0.2.2:8090/oauth/realms/...`** or **`.../realms/...`** depending on how Keycloak is exposed; keep emulator, Keycloak, and API consistent.

## Flavors and `--dart-define`

Values come from **`String.fromEnvironment`** at compile time (no checked-in `.env`).

**`AppConfig` defaults** (overridden by `--dart-define`):

| Field | Default when not passed |
|-------|-------------------------|
| `FLAVOR` | `dev` |
| `OAUTH_ISSUER` | *(empty — you must set for login)* |
| `OAUTH_CLIENT_ID` | `internal-comm-api` |
| `OAUTH_REDIRECT` | `com.example.chatchitganggang_mobile://oauthredirect` |
| `API_BASE_URL` | `http://localhost:8080` |
| `WS_BASE_URL` | `http://localhost:8080` |
| `LIVEKIT_URL` | *(empty)* |

| Define | Purpose | Example |
|--------|---------|---------|
| `FLAVOR` | `dev` / `staging` / `prod` (Android product flavors) | `dev` |
| `OAUTH_ISSUER` | Keycloak issuer (must match JWT `iss`) | `http://10.0.2.2:8090/oauth/realms/your-realm` |
| `OAUTH_CLIENT_ID` | OIDC public client id | `internal-comm-api` |
| `OAUTH_REDIRECT` | Redirect URI registered in Keycloak | see platform sections below |
| `API_BASE_URL` | REST API origin (no `/api` suffix unless your server is mounted that way) | `http://10.0.2.2:8080` |
| `WS_BASE_URL` | HTTP(S) base; app opens WebSocket at `{origin}/v1/ws?access_token=…` | `http://10.0.2.2:8080` |
| `LIVEKIT_URL` | LiveKit server (Phase D) | *(empty)* |

### Android

Gradle flavors **`dev`**, **`staging`**, **`prod`** are defined in `android/app/build.gradle.kts` (`applicationIdSuffix` for non-prod).

```bash
flutter run --flavor dev --dart-define=FLAVOR=dev \
  --dart-define=API_BASE_URL=http://10.0.2.2:8080 \
  --dart-define=WS_BASE_URL=http://10.0.2.2:8080 \
  --dart-define=OAUTH_ISSUER=http://10.0.2.2:8090/oauth/realms/your-realm \
  --dart-define=OAUTH_CLIENT_ID=internal-comm-api \
  --dart-define=OAUTH_REDIRECT=com.example.chatchitganggang_mobile://oauthredirect
```

`10.0.2.2` is the emulator alias for the host. Use a reachable host/IP for physical devices.

### iOS / desktop

Run with **`--dart-define`** as above. Xcode flavor schemes are optional; Android-specific **`--flavor`** does not apply on iOS.

### Web (Chrome)

**`flutter_appauth`** does not implement the authorize step on web; this repo uses **redirect + PKCE + token POST** instead. **`OAUTH_REDIRECT` must be `http://` or `https://`**.

1. Fix a dev port, e.g. **`--web-port 8081`**, so **Web origins** and **redirect URIs** stay stable.
2. Register **`OAUTH_REDIRECT`** (e.g. `http://localhost:8081/oauthredirect`) under **Valid redirect URIs**.
3. Add **`http://localhost:8081`** to **Web origins**.
4. From the same machine, **`OAUTH_ISSUER`** / API bases are usually **`localhost`** (not `10.0.2.2`).
5. **API CORS:** the Go server may not send CORS headers; for web→API calls you may need a dev proxy or server-side CORS (separate from Keycloak Web origins). See `docs/keycloak-browser.md` → *Cross-origin notes*.

```bash
flutter run -d chrome --web-port 8081 \
  --dart-define=FLAVOR=dev \
  --dart-define=API_BASE_URL=http://localhost:8080 \
  --dart-define=WS_BASE_URL=http://localhost:8080 \
  --dart-define=OAUTH_ISSUER=http://localhost:8090/oauth/realms/your-realm \
  --dart-define=OAUTH_CLIENT_ID=internal-comm-api \
  --dart-define=OAUTH_REDIRECT=http://localhost:8081/oauthredirect
```

**Release (web):**

```bash
flutter build web \
  --dart-define=API_BASE_URL=https://api.example.com \
  --dart-define=WS_BASE_URL=https://api.example.com \
  --dart-define=OAUTH_ISSUER=https://auth.example.com/oauth/realms/your-realm \
  --dart-define=OAUTH_CLIENT_ID=internal-comm-api \
  --dart-define=OAUTH_REDIRECT=https://app.example.com/oauthredirect
```

Add the same `--dart-define` flags to your IDE launch configuration (e.g. VS Code `launch.json` **`args`**).

## Project layout

```text
lib/
  app/           # Material shell, go_router
  core/          # config, providers, network (dio), ws, auth storage
  features/
    auth/        # login, OAuth session, refresh, me repository
    chat/        # Chats page (WS)
    shell/       # bottom nav, Settings, Calls placeholder
  main.dart      # web: OIDC callback before restoreOnLaunch()
```

**Main dependencies:** `dio`, `flutter_riverpod`, `go_router`, `flutter_secure_storage`, `flutter_appauth`, `web_socket_channel`, `crypto`, `web` (see `pubspec.yaml`).

## Getting started

```bash
flutter pub get
flutter analyze
flutter test
```

Then run a target (Android / Chrome) with the **`--dart-define`** lines that match your Keycloak realm, client, and API host.

- [Flutter documentation](https://docs.flutter.dev/)
