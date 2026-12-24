# Pulse — Full-Stack Pure-OMG Web Framework

<!-- {% raw %} (this page shows template tags; keep the website from acting on them) -->

Pulse is a batteries-included, zero-external-dependency full-stack web framework written entirely in OMG on top of OMG's non-blocking [`tools/lib/http.omg`](../lib/http.omg) HTTP/1.1 server.

## Quickstart

```omg
;;;omg
import "tools/pulse/pulse.omg" as pulse

alloc app := pulse.App({
    name: "Hello Pulse",
    version: "1.0.0",
    secret: "change-me-in-production",
})

app.use(pulse.request_id())
app.use(pulse.security_headers())
app.use(pulse.cors({}))

app.get_doc("/hello/:name", {
    summary: "Greet a caller by name",
    tags: ["Greeting"],
}, proc(ctx) {
    return ctx.json({message: f"Hello, {ctx.params.name}!"})
})

app.enable_docs()
app.listen(8080)
```

Then visit `http://127.0.0.1:8080/hello/world` or open the interactive API explorer at `http://127.0.0.1:8080/docs`.

## Architecture

| File | Responsibility |
| ---- | -------------- |
| `pulse.omg` | Unified facade (`App`, `TestClient`, re-exports, OpenAPI 3.0.3 generator, zero-CDN `/docs` explorer, live `http.omg` server adapter) |
| `context.omg` | `Context` request/response builder, cookie parser/formatter, schema `validate_data`, structured `HttpError` hierarchy & `abort(...)` |
| `router.omg` | Typed segment router (`:id<int>`, `:val<float>`, `*wildcard`), composable sub-routers (`mount`), onion middleware `compose`, `HEAD` fallback & `405 Allow` |
| `template.omg` | Jinja-style SSR `TemplateEngine` with AST caching, auto-HTML XSS escaping, `{% extends %}` / `{% block %}` / `{% include %}`, control flow & pipe filters |
| `orm.omg` | Atomic JSON snapshot `Database`, chainable `Query` builder (`where`, `filter`, `order_by`, `limit`, `offset`), OOP `Model` & `bind_model` |
| `auth.omg` | Base64URL, RFC 7519 HS256 JWT (`jwt_sign`/`jwt_verify`), salted iterated SHA-256 passwords (`hash_password`/`verify_password`), HMAC-signed cookie values |
| `middleware.omg` | Production middleware pack: `logger`, `request_id`, `cors`, `security_headers`, sliding-window `rate_limit`, `session`, `bearer_auth`, `static_files` |
| `demo_app.omg` | **Pulse Board** — dark-mode SSR + REST API engineering task board showcasing every framework subsystem |
| `pulse_test.omg` | End-to-end conformance & live-TCP test suite (`std/test`) |

## Key Features

- **Typed Routing & Onion Middleware**: Express/Koa-style `proc(ctx, next)` pipelines, prefix-mounted `Router` modules, typed `:id<int>` / `:val<float>` path parameters, automatic `HEAD -> GET` fallback, and `405 Method Not Allowed` with `Allow` headers.
- **Structured Validation & Errors**: Declarative `ctx.validate(schema)` and ORM record validation emit structured `422` JSON payloads; `abort(...)` and `find_or_fail(...)` unwind cleanly from any depth into typed HTTP responses.
- **Jinja-Style SSR Templates**: Auto-escaping `{{ expr }}` protects against XSS by default, with multi-level template inheritance, partials, `loop.*` metadata, and pipe filter chains.
- **Atomic ORM Persistence**: Supports `:memory:` for tests or disk-backed JSON snapshots persisted atomically via temp file + `file_rename`.
- **Zero-Dependency Auth**: Pure-OMG constant-time HS256 JWTs, salted SHA-256 password hashing, and tamper-proof HMAC-signed session cookies.
- **Auto-Generated OpenAPI 3.0.3 & `/docs`**: `app.enable_docs()` exposes `/openapi.json` and a self-contained dark-mode `/docs` explorer with live "Try it out" execution and Bearer JWT support — no external CDNs required.
- **Zero-Socket `TestClient`**: Shares `App.handle(req)` with the live HTTP server and maintains an automatic Cookie Jar across requests.

## Running the Demo App (Pulse Board)

Linux / macOS:

```sh
bin/omg tools/pulse/demo_app.omg 8090
# Persist tasks to disk:
bin/omg tools/pulse/demo_app.omg 8090 --db pulse_board.json
```

Windows:

```powershell
bin\omg.exe tools\pulse\demo_app.omg 8090
# Persist tasks to disk:
bin\omg.exe tools\pulse\demo_app.omg 8090 --db pulse_board.json
```

Open:
- `http://127.0.0.1:8090/` — **Pulse Board** dark-mode glassmorphic UI (click **Demo Login** using seeded credentials `demo` / `pulse1234`)
- `http://127.0.0.1:8090/docs` — Interactive OpenAPI 3.0.3 API Explorer
- `http://127.0.0.1:8090/openapi.json` — Raw OpenAPI 3.0.3 JSON spec

## Testing

Discover and run the full test suite (CRUD, auth, sessions, XSS escaping, OpenAPI, middleware, atomic disk persistence, and live TCP HTTP/1.1 roundtrips):

```sh
# Linux / macOS
bin/omg --test tools/pulse

# Windows
bin\omg.exe --test tools\pulse
```

You can also compile `pulse_test.omg` to a standalone native x86-64 executable and run it directly:

```powershell
bin\omg.exe --build tools\pulse\pulse_test.omg pulse_test.exe
.\pulse_test.exe
```

<!-- {% endraw %} -->
