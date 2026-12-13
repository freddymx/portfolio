# FotocasaPro — Integration layer (intermediate API) over Inmofactory

> CV-oriented technical sheet, **backend focus**. Verified against the `fotocasapro` repository (12 commits).
> See also: `FICHA-TECNICA-DATUM-BACKEND.md` · `FICHA-TECNICA-B24-BACKEND.md` · Spanish version: `FICHA-TECNICA-FOTOCASAPRO-BACKEND.md`

---

## 1. Positioning

An intermediate API that **normalises and serves** property and lead data from Inmofactory (Fotocasa Pro), shielding the rest of the ecosystem from provider changes with its own contract under `/api/v1`.

**CV headline:**
> Backend for an anti-corruption layer over a third-party API: own contract, synchronisation and reporting.

---

## 2. Stack

| Area | Technology |
|---|---|
| Framework | Laravel 11.31, PHP 8.2+ |
| Persistence | MySQL + SQLite (tests), `DB::transaction` on writes |
| API | REST `/api/v1`, JSON enforced by middleware |
| Integration | Inmofactory / Fotocasa Pro through the `Http` client with a Bearer token |
| Observability | `Benchmark::measure`, `Http::recorded`, per-endpoint logging |
| Testing | Pest installed (no suite implemented) |

---

## 3. What it solves

The provider exposes several APIs with different contracts (`/api/property`, `/api/v2/property/{id}`, `/api/publication/property`, `/api/v2/ads`). Consuming them directly from every client creates coupling and duplicated logic.

The project acts as an **HTTP middleware**: it queries, normalises, persists and serves a stable contract.

- **Properties**: published, unpublished, by month/year, monthly counts, full CRUD.
- **Leads**: general listing and latest leads.
- **Synchronisation**: `sync-properties` and `clean-properties` commands to reconcile the local DB with the provider.
- **Typed statuses**: `published`, `ended`, `cancelled`, `error`, `archived`.

---

## 4. Architecture

```
app/
├── Http/Controllers/API/   # PropertyController, LeadsController
├── Services/               # FotocasaApiService, ApiResponseFormatter
├── Models/                 # Property, Publicacion, PublicationQuery,
│                           # Agencia, Inmobiliaria, Inmuebles_boe, Lotes_boe,
│                           # Subastas_boe, User
├── Console/Commands/       # SyncProperties, CleanProperties
├── Enums/                  # PropertyStatusEnum, FotocasaResponseEnum
├── Helpers/ApiResponse.php # uniform response
└── Http/Middleware/        # EnsureJsonResponse, ForceJsonResponse, ApiKeyMiddleware
```

Technical decisions:

- **A single provider service** (`FotocasaApiService`) owns endpoints, headers and caching; the controller never sees URLs.
- **Centralised response formatting** (`ApiResponseFormatter` + `ApiResponse`) so every endpoint returns the same shape.
- **Transactional writes**: create, update and delete go through `DB::transaction`, including the provider call.
- **Per-endpoint TTL cache** and latency measurement with `Benchmark::measure` + `Http::recorded` to understand the real cost of each call.
- **`EnsureJsonResponse` middleware** guaranteeing JSON even on errors.

---

## 5. Technical challenges

1. **Unstable third-party contract**: isolated behind a service with versioned endpoints (`v2`), so a provider change touches a single file.
2. **Consistency between the external API and the local DB**: writes are transactional and synchronisation is explicit (`sync-properties`), never implicit per request.
3. **Heterogeneous responses**: normalised in a single formatter with predictable codes and structure.
4. **Latency diagnosis**: `Benchmark` and `Http::recorded` instrumentation per endpoint, plus selective caching.

---

## 6. Metrics

| Metric | Value |
|---|---|
| PHP files | 25 |
| PHP lines | 2,953 |
| Models | 9 |
| Services | 2 |
| `/api/v1` endpoints | 13 |
| Commands | 2 |
| Commits | 12 |

---

## 7. CV bullets

- Built an **anti-corruption layer** over the Inmofactory/Fotocasa Pro API: an own `/api/v1` contract that shields the rest of the system from provider changes.
- Implemented **13 property and lead endpoints** with unified response formatting, period filtering and monthly counts.
- Ensured **transactional consistency** between the external API and the local database on create, update and delete.
- Instrumented outbound calls with **latency measurement and per-endpoint caching**, lowering integration cost.
- Automated data reconciliation with **two sync and cleanup commands**.

---

## 8. Impact statement

> “I shielded the rest of the product from a third-party API with an unstable contract, exposing our own `/api/v1` that is testable and latency-instrumented.”

---

## 9. Verification

| Claim | Evidence |
|---|---|
| 13 `/api/v1` endpoints | `routes/api.php` |
| Single provider service | `app/Services/FotocasaApiService.php` |
| Provider v2 endpoints | `app/Services/FotocasaApiService.php` (`/api/v2/property`, `/api/v2/ads`) |
| Unified formatting | `app/Services/ApiResponseFormatter.php`, `app/Helpers/ApiResponse.php` |
| Transactions | `app/Http/Controllers/API/PropertyController.php` (`DB::transaction`) |
| Instrumentation | `Benchmark::measure`, `Http::recorded` in `FotocasaApiService` |
| Sync commands | `app/Console/Commands/{SyncProperties,CleanProperties}.php` |
| Statuses | `app/Enums/PropertyStatusEnum.php` |

*Note: Pest is installed but there is no real test suite, and the API key middleware is not applied to routes. Avoid claiming coverage or protected endpoints.*
