# Datum — Technical Sheet (Backend-focused)

> CV-oriented document, **written for a backend role**. Every claim was verified against the `main` branch; the verification table at the end maps each claim to its source file.
> Spanish backend version: `docs/FICHA-TECNICA-DATUM-BACKEND.md` · General version: `docs/FICHA-TECNICA-DATUM.md`

---

## 1. Positioning (one line)

Backend for a judicial auction platform: **ingestion from external sources, normalisation of dirty data, automated valuation and idempotent publishing to listing portals**, built on Laravel 11 and MySQL across a two-connection legacy schema.

**CV headline:**
> Backend engineer specialised in Laravel/PHP: integration services, asynchronous processing and data pipelines on legacy schemas.

---

## 2. Backend stack

| Area | Technology |
|---|---|
| Language | PHP 8.2+ (`declare(strict_types=1)` in newer code) |
| Framework | Laravel 11.57 (explicit kernels and providers, Laravel 10-style layout) |
| Persistence | MySQL 8, **two connections** (`mysql` + `subastafacil_db`), SQLite in-memory for tests |
| Async | `database` queue driver (SQS available in config), 11 jobs |
| Scheduling | `app/Console/Kernel.php` + `routes/console.php`, custom cron expressions |
| HTTP clients | Guzzle 7 and `Illuminate\Support\Http` (15 files with outbound calls) |
| Browser automation | `spatie/browsershot` (scraping with session and cookies) |
| API auth | Laravel Sanctum + a custom `ApiKeyMiddleware` |
| RBAC | `spatie/laravel-permission` + 17 policies |
| Multimedia | `spatie/laravel-medialibrary` |
| Quality | PHPUnit 10, PHPStan + Larastan level 5, Laravel Pint |
| Observability | Dedicated log channels, `log-viewer`, activity event subscriber |

---

## 3. Architecture

### 3.1 Layers

```
app/
├── Http/Controllers/    # 9 thin controllers
├── Services/            # 14 services: integrations + publishing logic
├── Jobs/                # 11 queued jobs (several ShouldBeUnique)
├── Console/Commands/    # 23 Artisan commands, most with --dry-run
├── Models/              # 41 Eloquent models
├── Policies/            # 17 policies
├── Support/             # Value Objects: ReferenceCode, ReferenciaSubasta
├── Helpers/             # RCHelper (Catastro), DataHelper, FileHelper, TemplateDesc
├── Enums/               # ServiceType, AlertTypeEnum, InmofactoryResponseCode
├── Events/ Listeners/   # SubastaStateChecked + ActivityLogEventSubscriber
└── Utils/               # HttpErrors (HTTP status catalogue)
```

**Convention:** controllers validate and delegate; business logic lives in services; long-running work goes to jobs; repeatable operational work becomes idempotent commands. `PublicacionService` (1,200+ lines) is the domain core and the point where portals, reference codes and property data converge.

### 3.2 Data model on a legacy schema

The system **did not rewrite the database**: it coexists with the previous product's schema.

- Connection `subastafacil_db`: **22 Eloquent models mapped to pre-populated tables** (`inmuebles_boe`, `lotes_boe`, `subastas_boe`, `pujas_boe`, `ordenes_puja`, `provincias`, `municipios`, `agencias`, `representados`).
- Connection `mysql`: tables owned by the new product (users, publications, interests, newsletter, alerts, prospects).
- Legacy constraints handled explicitly: `$timestamps = false`, non-conventional primary keys (`id_inmueble_boe`, `id_lote_boe`), Spanish naming, and `hasOneThrough` relations where no direct FK exists.
- `protected $with` on the main models forces eager loading and avoids N+1 in listings.
- **32** index, unique and foreign-key definitions declared across migrations.

### 3.3 Domain Value Objects

- `ReferenceCode`: format `{id_inmueble_boe}-{agency_suffix}`. Encapsulates `create`, `parse`, `isValid`, `equals`, ID and suffix normalisation. Prevents the publication-code format from being duplicated as loose strings across the codebase.
- `ReferenciaSubasta`: parses and resolves an auction reference to its property.

---

## 4. External data ingestion

### 4.1 BOE (judicial auctions)

- `ApiService`: Guzzle client with a `base_uri`, 30 s timeout, a 1 s `Sleep` between calls to avoid hammering the source, and translation of `ClientException` / `ConnectException` into error structures with status and body logging.
- `BoeSubastaService`: a three-step HTTP scraper for the auction **closing date** — form POST to `subastas_ava.php`, regex extraction of the `idBus`, GET to `detalleSubasta.php`, then HTML parsing with `html_entity_decode` and a tolerant regex. It fails in a controlled way (`null`) and logs structured context.

### 4.2 Social Security (second auction source)

- `ImportTask` (a job running up to **1 hour**): navigates `w6.seg-social.es`, **maintains a session with a cookie jar**, walks through **34 result pages** and normalises the data.
- Implements `ShouldQueue` + `ShouldBeUnique`, with `maxRetries = 3`, attempt tracking and a `failed()` hook.
- Uses Browsershot for the steps that require JavaScript execution.

### 4.3 Data enrichment

| Source | Contribution | Implementation |
|---|---|---|
| Catastro (Land Registry) | reference, surface, year, coordinates | `RCHelper` with `DOMDocument`/`DOMXPath` |
| Catastro (RC) | surface derived from the cadastral reference | `SurfaceRCService` |
| Free text | surface inferred from the description | `SurfaceTextService` |
| Descriptions | bedrooms and bathrooms from natural language (including spelled-out numbers) | `PropertyCharacteristicsExtractorService` |
| INE (National Statistics) | net income per capita by municipality (indicator 284048) | `INERentaService` with 24 h cache and an external municipal dataset |
| MIVAU (Housing Ministry) | rental price by municipality | `MinisterioViviendaService`, CSV consumed via **streaming** |
| Idealista | market valuation | `idealistaValue` command + dedicated controller |
| Nominatim / Yandex | geocoding and static maps | helpers and views |

---

## 5. Asynchronous processing

### 5.1 Jobs (11)

Patterns applied consistently:

- **`ShouldBeUnique`** on jobs that must not overlap (`ImportTask`, `ProcessExcelIdJob`, `ActualizarReferenciasJob`, `ImportInmofactoryPropertiesJob`).
- **Explicit retries and timeouts** per job: `tries`, `timeout` (up to 3600 s for imports), `failed()` with notification and logging.
- **Transactions** in bulk-update jobs (`ActualizarCarterasJob`, `ActualizarReferenciasJob`).
- Business jobs: new-bid detection, auction state checks, property import, prospect sync, newsletter campaigns and campaign completion.

### 5.2 Scheduler

- Tasks using `withoutOverlapping()` with expiry windows, per-task log output and **email notification on success or failure**.
- Custom cron expressions (`0 10,16 * * 1,3,5` for income sync; `0 8,17,22 * * *` for bedrooms/bathrooms).
- Bid detection every 2 minutes; newsletter every 5; prospect sync hourly; property publishing daily at 04:00.

---

## 6. Scale and performance

- **Streaming** of the Housing Ministry CSV to avoid loading the whole file into memory.
- Batched commands with `--limit` for syncs of tens of thousands of records (`inmuebles:sync-renta --limit=10000`).
- TTL-based caching in 20+ places: `Cache::remember` for 6 h on max bid per lot, 24 h on INE data, plus per-portal publication caches and prospect caches.
- Aggregated subqueries (`MAX(valor) GROUP BY id_lote_boe`) instead of loading collections and aggregating in PHP.
- `beforeQuery` to rewrite column references when a complex query switches table aliases.
- `aaronfrancis/fast-paginate` for efficient pagination over large tables.

---

## 7. API and security

- **Sanctum** for the user endpoint and a custom **`ApiKeyMiddleware`** for the property catalogue.
- **Rate limiting**: `throttle:60,1` on province/municipality/postcode searches and `throttle:20,1` on the date-time endpoint.
- **Implicit per-resource versioning**: `/propiedad/{id}`, `/propiedad/provincia/{prov}`, `/propiedad/municipio/{muni}`, `/propiedad/codigo_postal/{cp}`, `/now`.
- Heterogeneous identifier resolution in a single endpoint (`12345`, `12345-S`, `SUB-AB-1234-12345`) without pushing that complexity onto clients.
- **CRM webhook** authenticated by `application_token`, handling events (`ONCRMCONTACTUPDATE`), creating or updating the user, assigning a role and sending credentials.
- **Sensitive field encryption** (`PublicationQuery` via `Encrypter`) plus `utils:recrypt-publication-queries` to **rotate the APP_KEY without data loss**.
- 17 policies + panel-visibility permissions; request and command auditing through an event subscriber.

---

## 8. Quality and engineering

- **17 test classes** (15 feature + 2 unit) on SQLite in-memory: scraping services, dry-run commands, reference resolution, publication pages and forms.
- **PHPStan/Larastan level 5** over `app/` and **Pint** for style.
- **Auditable commands**: `--dry-run` by default, explicit `--apply` and scoped actions (`--accion=borrar|republicar`), designed to run safely in production.
- **Structured logging** with dedicated channels (a separate `vip_log`) and context on every integration error.

---

## 9. Repository metrics

| Metric | Value |
|---|---|
| PHP files in `app/` | 307 |
| PHP lines in `app/` | ~35,500 |
| Eloquent models | 41 |
| Migrations | 41 |
| Services | 14 |
| Artisan commands | 23 |
| Jobs | 11 |
| Policies | 17 |
| Controllers | 9 |
| Indexes / uniques / FKs | 32 |
| Files with outbound HTTP calls | 15 |
| Tests | 17 |
| Commits on `main` | 326 |

---

## 10. CV bullets (backend)

- Designed and implemented the **ingestion and publishing pipeline** of an auction platform: from external sources (BOE, Social Security) to three real-estate portals, with idempotent publishing and per-operation state tracking.
- Integrated **eight APIs and public data sources** (Catastro, INE, MIVAU, Bitrix24, Fotocasa Pro, Inmofactory, Idealista, Nominatim) and published to **three portals** (Fotocasa, Habitaclia and Inmofactory), wrapping each integration in services with timeouts, retries and structured logging.
- Modelled the domain on a **legacy MySQL schema** — 22 models mapped to existing tables — with two simultaneous connections, without data migration or service downtime.
- Built resilient scrapers, including one with **cookie-based sessions, 34-page pagination and a 1-hour job**, protected by `ShouldBeUnique` and bounded retries.
- Implemented **asynchronous processing** with 11 jobs (uniqueness, timeouts, transactions and failure hooks) and a scheduler with overlap control and error alerting.
- Cut query cost with **default eager loading, TTL caching, aggregated subqueries and efficient pagination**.
- Hardened the exposed surface with **Sanctum + a custom API key, rate limiting, RBAC with 17 policies and field-level encryption with key rotation**.
- Left behind **17 tests** on SQLite in-memory, level-5 static analysis and operational commands that default to dry-run.

---

## 11. Impact statements (pick one)

- “Automated the full real-estate publishing cycle: from BOE detection to a live listing on three portals, with no manual step.”
- “Integrated the company's legacy schema without migrating data or stopping operations, running two MySQL connections inside the same domain.”
- “Designed import jobs with uniqueness, retries and transactions so a failure in an external source never corrupts the data.”

---

## 12. Verification notes

| Claim | Evidence |
|---|---|
| Two MySQL connections | `config/database.php`; `protected $connection` in `app/Models/*` |
| Multi-portal publishing | `app/Services/PublicacionService.php`, `FotocasaproService.php`, `InmofactoryService.php` |
| BOE scraping | `app/Services/BoeSubastaService.php`, `ApiService.php` |
| Social Security scraping | `app/Jobs/ImportTask.php` |
| Unique jobs / retries / transactions | `app/Jobs/*.php` (`ShouldBeUnique`, `tries`, `timeout`, `DB::transaction`) |
| Scheduler | `app/Console/Kernel.php`, `routes/console.php` |
| Caching | `app/Services/INERentaService.php`, `B24Service.php`, `FotocasaproService.php`, `app/Models/Propiedad.php` |
| API and throttling | `routes/api.php` |
| Encryption and key rotation | `app/Console/Commands/RecryptPublicationQueries.php` |
| Quality | `phpunit.xml`, `phpstan.neon`, `tests/` |
| Metrics | file counts and `git log` on `main` |

---

*The metrics in section 9 are a snapshot of the repository at the time of writing. Re-validate them before sending the CV.*
