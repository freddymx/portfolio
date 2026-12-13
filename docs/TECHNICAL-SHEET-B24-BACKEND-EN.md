# B24 — Integration hub: real-estate portals, email and Bitrix24

> CV-oriented technical sheet, **backend focus**. Verified against the `b24` repository (main branch, 246 commits).
> Datum backend: `FICHA-TECNICA-DATUM-BACKEND.md` · Spanish version: `FICHA-TECNICA-B24-BACKEND.md`

---

## 1. Positioning

A backend that **connects eight real-estate portals to Bitrix24**: it ingests lead notifications over IMAP, extracts the auction reference with regex, creates or updates the CRM lead and exposes a REST API for leads, prospects, contacts, Excel files and auction state.

**CV headline:**
> Backend engineer for an integration hub: email → parsing → CRM, across eight external sources and a unified API.

---

## 2. Stack

| Area | Technology |
|---|---|
| Framework | Laravel 11, PHP 8.2+ |
| CRM | Bitrix24 via `andrey-tech/bitrix24-api-php`, custom Facade and a `call` / `batch` client |
| Email | IMAP through three libraries (`ddeboer/imap`, `webklex/php-imap`, `directorytree/imapengine`) |
| Data | MySQL with **three connections** (`mysql`, `subastafacil_db`, `datum_db`) |
| Excel | `maatwebsite/excel`, `spatie/simple-excel`, `shuchkin/simplexlsx` |
| Logging | Custom Monolog handler that emails log records |
| API | REST with per-endpoint throttling |

---

## 3. What it solves

Portals (Fotocasa, Habitaclia, Idealista, Milanuncios, Pisos.com, Indomio, ListGlobally, Fotocasa Pro) **have no uniform lead API**: they notify by email. The system turns that noise into CRM records.

```
Portal → notification email → IMAP → per-portal parser → auction reference
      → lookup in the BOE database → Lead/Prospect create or update → Bitrix24
```

- `LeadFinder` orchestrates one service per portal and **normalises subject/body with portal-specific patterns**.
- Three regexes recognise heterogeneous references: auction (`SUB-XX-1234-1234X`), property (`A-1234`) and lot (`A1234`).
- Deduplication and enrichment by resolving the reference against `inmuebles_boe` / `lotes_boe` / `subastas_boe`.

---

## 4. Architecture

```
app/
├── Http/Controllers/Api/   # LeadController, ProspectController, VipController,
│                           # ExcelController, SubastaController, LeadFinder
├── Services/               # 8 portal services + Bitrix24 + IMAP + agencies
├── Models/                 # 26 models (20 on subastafacil_db, 2 on datum_db)
├── Enums/                  # LEAD_FIELDS, STATUS_ID, SOURCE_ID, CUSTOMER_TYPE,
│                           # SERVICE_TYPE, ResponseCodes, Bitrix{Email,Phone}Type
├── Facades/Bitrix24.php    # static access to the CRM client
├── Imports/                # bulk load from Excel
└── Logging/                # LaravelMailHandler + CreateMailLogger
```

Decisions worth mentioning:

- **One service per portal**, all exposing the same shape (`getEmails()`), so they can be aggregated in a loop with no provider conditionals.
- **Enums holding the CRM's real field IDs** (`UF_CRM_...`) instead of magic strings spread across the codebase.
- **Three MySQL connections side by side**: the hub reads from the legacy auction database and writes to its own.
- **Bitrix24 `batch`** calls to group requests and cut round-trips.

---

## 5. Technical challenges

1. **Heterogeneous email parsing**: every portal formats differently; solved with one service per provider and centralised reference regexes.
2. **Minute-level sync** (`search:leads`) with failure email alerts and no overlapping runs.
3. **Mapping a heavily customised CRM**: `UF_CRM_*` fields encapsulated in typed enums, making the code resilient to CRM configuration changes.
4. **Reading CRM Drive/Docs files** by name and folder, with download and local caching.
5. **Actionable logging**: a Monolog handler that emails critical logs, removing the need to SSH into the server.

---

## 6. Metrics

| Metric | Value |
|---|---|
| PHP files | 71 |
| PHP lines | 9,197 |
| Models | 26 |
| Services | 14 (8 portal + 6 platform) |
| REST endpoints | 35 |
| MySQL connections | 3 |
| Commits | 246 |

---

## 7. CV bullets

- Built an **integration hub** between eight real-estate portals and Bitrix24, turning notification emails into deduplicated, enriched CRM leads.
- Implemented a **per-provider parser** behind a common interface, with regexes tolerating three different reference formats.
- Encapsulated **a dozen custom CRM fields** in typed enums, removing magic strings from the domain.
- Designed a **35-endpoint REST API** (leads, prospects, contacts, Excel, Drive, auctions) with per-endpoint throttling.
- Operated the system with a **minute-level scheduler** and failure email alerts, plus a Monolog handler reporting critical logs.

---

## 8. Impact statement

> “I turned the noise from eight real-estate portals —which only notify by email— into structured, deduplicated leads inside the CRM.”

---

## 9. Verification

| Claim | Evidence |
|---|---|
| 8 portal services | `app/Services/{fotocasaPro,fotocasa,habitaclia,idealista,milanuncios,pisos,listGlobally,Indomio}Service.php` |
| Bitrix24 + batch | `app/Services/B24ApiService.php`, `app/Facades/Bitrix24.php`, `app/Services/Bitrix24API.php` |
| IMAP ingestion | `app/Services/ImapService.php`, `app/Services/ImapEngineService.php`, `app/Http/Controllers/Api/LeadFinder.php` |
| Reference regexes | `app/Http/Controllers/Api/LeadFinder.php` (`$subasta_pattern`, `$inmueble_pattern`, `$lote_pattern`) |
| Minute-level scheduler | `routes/console.php` |
| Email log handler | `app/Logging/LaravelMailHandler.php` |
| Three connections | `rg "connection = '" app/Models` |
| 35 endpoints | `php artisan route:list --path=api` |

*Note: the API key middleware is declared but not applied to routes; do not claim protected endpoints.*
