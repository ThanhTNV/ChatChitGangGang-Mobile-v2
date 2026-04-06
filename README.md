# chatchitganggang_mobile

Internal comm Flutter client (Keycloak OIDC, REST, WebSocket, LiveKit). See `output/flutter-implementation-plan.md` and `docs/keycloak-flutter.md`.

## Keycloak Admin Console: configure the Flutter app (OIDC)

Use the **Admin Console** (e.g. `http://localhost:8090` for local Docker). Steps below match a **native** Flutter app using **authorization code + PKCE** (`flutter_appauth`).

1. **Realm** — Select an existing realm or **Create realm** and give it a name (e.g. `internal-comm`). All client settings are scoped to this realm.

2. **Create the client** — In the left menu, open **Clients** → **Create client** (or **Create**).
   - **Client type:** OpenID Connect.
   - **Client ID:** Use the same value you pass as **`OAUTH_CLIENT_ID`** (e.g. `internal-comm-mobile`).
   - **Next** (or continue the wizard).

3. **Make it a public mobile client**
   - Turn **Client authentication** **OFF** (this is a *public* client; no client secret on the device).
   - Enable **Standard flow** (authorization code). This app does **not** use the resource-owner-password flow.
   - Leave **Direct access grants** **OFF** unless you have a specific reason (recommended off for production mobile).
   - Save / finish the wizard.

4. **PKCE** — For public clients, Keycloak expects **PKCE** (this app sends **S256**). In recent Keycloak versions this is allowed by default for code flow; if you see an explicit **Proof Key for Code Exchange** / PKCE option, ensure code flow with PKCE is permitted (no “force plain PKCE only” restriction that blocks S256).

5. **Valid redirect URIs** — Under the client’s **Login settings** (or **Access settings**, depending on version), set **Valid redirect URIs** to the **exact** redirect URL the app uses — the same string as **`OAUTH_REDIRECT`**.
   - Example (matches the default in `AppConfig`):  
     `com.example.chatchitganggang_mobile://oauthredirect`
   - Keycloak treats this as an **exact** match (no wildcards unless you deliberately use patterns Keycloak supports). If you change the scheme/host in Android/iOS native config, update Keycloak and **`OAUTH_REDIRECT`** together.

6. **Web origins** (optional) — Needed for **Flutter web** (browser) calling Keycloak with XHR/fetch. For **Android/iOS** native apps using the system browser / custom tab, **Web origins** can usually stay **empty**. If you ship a **web** build, add the dev origin (e.g. `http://localhost:8080`).

7. **Scopes / mappers** — Ensure the client can request **`openid`**, **`profile`**, and **`email`** (default client scopes usually include these). Details and API claims are described in [`docs/keycloak-flutter.md`](docs/keycloak-flutter.md).

8. **Backend alignment** — Your API must use the same issuer the tokens carry in **`iss`**:
   - Set **`OAUTH_ISSUER`** in Flutter to that issuer string, e.g. `http://localhost:8090/realms/your-realm` or, from an **Android emulator** reaching Keycloak on the host, often `http://10.0.2.2:8090/realms/your-realm`.
   - **`iss` in the JWT must match** what the API expects (`KEYCLOAK_ISSUER`). If Keycloak issues tokens with `iss` using a hostname the phone cannot reach, fix **hostname / frontend URL** in Keycloak or use a reachable URL so emulator/device, Keycloak, and API agree.
   - Set **`KEYCLOAK_AUDIENCE`** on the API to your **resource audience** or, for many public mobile clients, to the **same Client ID** as **`azp`** (see [`docs/keycloak-flutter.md`](docs/keycloak-flutter.md)).

## Flavors and configuration

Configuration uses **`--dart-define`** (no secrets in the repo).

| Define | Purpose | Example |
|--------|---------|---------|
| `FLAVOR` | Logical flavor: `dev`, `staging`, `prod` | `dev` |
| `OAUTH_ISSUER` | Keycloak issuer (JWT `iss`) | `http://10.0.2.2:8090/realms/your-realm` |
| `OAUTH_CLIENT_ID` | OIDC public client id | `internal-comm-mobile` |
| `OAUTH_REDIRECT` | Must match Keycloak **Valid redirect URIs** and native URL handler | `com.example.chatchitganggang_mobile://oauthredirect` |
| `API_BASE_URL` | REST API origin | `http://10.0.2.2:8080` |
| `WS_BASE_URL` | WebSocket origin; app connects to `{origin}/v1/ws?access_token=…` | `http://10.0.2.2:8080` |
| `LIVEKIT_URL` | LiveKit server URL (Phase D) | (empty until wired) |

### Android (Gradle flavors)

Use **`dev`**, **`staging`**, or **`prod`** so the correct application id suffix and label are applied:

```bash
flutter run --flavor dev --dart-define=FLAVOR=dev \
  --dart-define=API_BASE_URL=http://10.0.2.2:8080 \
  --dart-define=WS_BASE_URL=http://10.0.2.2:8080 \
  --dart-define=OAUTH_ISSUER=http://10.0.2.2:8090/realms/your-realm \
  --dart-define=OAUTH_CLIENT_ID=internal-comm-mobile \
  --dart-define=OAUTH_REDIRECT=com.example.chatchitganggang_mobile://oauthredirect
```

Register the same **`OAUTH_REDIRECT`** value on the Keycloak client. Android/iOS URL handlers are preconfigured for the default scheme `com.example.chatchitganggang_mobile` and host `oauthredirect`; change them if you override `OAUTH_REDIRECT`.

`10.0.2.2` is the Android emulator’s alias for the host machine.

### iOS / desktop

Until Xcode schemes are added for each flavor, you can run without `--flavor` and rely on **`--dart-define`** only (Android flavors remain optional but recommended there).

### Web (Chrome / browser)

**Auth on web:** The [`flutter_appauth`](https://pub.dev/packages/flutter_appauth) plugin does **not** implement `authorizeAndExchangeCode` in the browser. This app uses a **full-page redirect** to Keycloak, **PKCE** (`sessionStorage` + S256), and a **token-endpoint** `authorization_code` exchange instead. **`OAUTH_REDIRECT` must be `http://…` or `https://…`** (custom URL schemes are for Android/iOS only).

There is **no** separate `.env` file in this project: values come from **`String.fromEnvironment`**, so you pass them at **compile time** with **`--dart-define`** (same keys as the table above).

1. **Pick a stable dev URL** — Flutter serves the app at `http://localhost:<port>/` (port changes unless you fix it). Example: use **`--web-port 8081`** so the app origin is always `http://localhost:8081`.

2. **Redirect URI for OIDC** — For **web**, **`OAUTH_REDIRECT`** must be an **`http://localhost:…` URL** Keycloak accepts (not the custom `com.example…://` scheme used for Android/iOS). Register that **exact** URL under the client’s **Valid redirect URIs**, and set the same value in **`OAUTH_REDIRECT`**. Example:  
   `http://localhost:8081/oauthredirect`  
   (Confirm the path your OIDC library uses for the web callback; align Keycloak and **`OAUTH_REDIRECT`**.)

3. **Issuer and API** — From a browser on the same machine, **`OAUTH_ISSUER`** and **`API_BASE_URL`** are usually **`http://localhost:8090/...`** and **`http://localhost:8080`** (not `10.0.2.2`).

4. **Keycloak Web origins** — Add your app origin (e.g. **`http://localhost:8081`**) to the client’s **Web origins** so the browser is allowed to talk to Keycloak.

5. **CORS on the API** — The Go API must allow the web app origin in **CORS** for `GET /v1/me` etc., or proxy the API through the same host as the Flutter web app in dev.

**Run example:**

```bash
flutter run -d chrome --web-port 8081 \
  --dart-define=FLAVOR=dev \
  --dart-define=API_BASE_URL=http://localhost:8080 \
  --dart-define=WS_BASE_URL=http://localhost:8080 \
  --dart-define=OAUTH_ISSUER=http://localhost:8090/realms/your-realm \
  --dart-define=OAUTH_CLIENT_ID=internal-comm-mobile \
  --dart-define=OAUTH_REDIRECT=http://localhost:8081/oauthredirect
```

**Release build:**

```bash
flutter build web --dart-define=API_BASE_URL=https://api.example.com \
  --dart-define=OAUTH_ISSUER=https://auth.example.com/realms/your-realm \
  --dart-define=OAUTH_CLIENT_ID=... \
  --dart-define=OAUTH_REDIRECT=https://app.example.com/oauthredirect
```

IDEs: add the same `--dart-define=...` flags under **Run / launch configuration** (e.g. VS Code **`args`** in `launch.json`).

## Getting Started

- [Flutter documentation](https://docs.flutter.dev/)
