# Technical Portfolio — Backend

> Index of the portfolio's technical sheets. Every project has a **backend sheet in English** and its **Spanish counterpart**.
> All figures were verified against the code, not estimated.
>
> Spanish version: [PORTFOLIO.md](./FICHA-TECNICA-SUBASTAFACIL.md)

---

## 1. Positioning

Backend engineer focused on **PHP/Laravel**, system integration and data pipelines. All four projects share the same pattern: **messy external sources → normalisation → persistence → service to other systems**.

If I had to sum it up in one line for a recruiter:

> “I build backends that talk to third parties who don't agree with each other: portals with no API, legacy schemas, captchas, emails and CRMs.”

---

## 2. The four projects

| Project | What it is | Key stack | Scale | Sheet |
|---|---|---|---|---|
| **Datum** | Judicial auction platform: ingestion, enrichment, valuation and multi-portal publishing | Laravel 11 · MySQL ×2 · Filament 3 | 307 files / ~35.5k lines / 326 commits | [EN](./DATUM-TECHNICAL-SHEET-BACKEND-EN.md) · [ES](./FICHA-TECNICA-DATUM-BACKEND.md) |
| **b24** | Integration hub between 8 real-estate portals, email and Bitrix24 | Laravel 11 · IMAP · MySQL ×3 | 71 files / 9,197 lines / 246 commits | [EN](./TECHNICAL-SHEET-B24-BACKEND-EN.md) · [ES](./FICHA-TECNICA-B24-BACKEND.md) |
| **laravel-login-boe** | Login and session automation on portals with no API, using AI and a human fallback | Laravel 12 · Chrome CDP · DeepSeek · IMAP | 30 files / 4,085 lines / 147 commits | [EN](./TECHNICAL-SHEET-LARAVEL-LOGIN-BOE-BACKEND-EN.md) · [ES](./FICHA-TECNICA-LARAVEL-LOGIN-BOE-BACKEND.md) |
| **FotocasaPro** | Anti-corruption layer over the Inmofactory API (own `/api/v1` contract) | Laravel 11 · MySQL · Pest | 25 files / 2,953 lines / 12 commits | [EN](./TECHNICAL-SHEET-FOTOCASAPRO-BACKEND-EN.md) · [ES](./FICHA-TECNICA-FOTOCASAPRO-BACKEND.md) |

*Product-oriented (not backend-only) Datum sheet, Spanish only: [FICHA-TECNICA-DATUM.md](./FICHA-TECNICA-DATUM.md)*

---

## 3. Project pitches

### Datum — the flagship

A complete platform: it pulls auctions from the Spanish Official Gazette (BOE), enriches them with Land Registry, INE and Housing Ministry data, estimates market value and **publishes each property to three portals idempotently**.

- Models the domain on a **legacy schema across two MySQL connections** with no data migration.
- Full pipeline: ingestion → normalisation → valuation → publishing → tracking.
- The backend sheet is the deepest: jobs, scheduler, caching, security and testing.

**Demonstrates:** service architecture, multi-source integration, legacy persistence, production operation.

### b24 — the integration hub

Eight real-estate portals that **only notify by email**. The system turns them into structured leads inside Bitrix24.

- One service per provider behind a common interface, with centralised reference regexes.
- CRM custom fields encapsulated in typed enums.
- **35 REST endpoints** over leads, prospects, contacts, Excel and Drive.

**Demonstrates:** dirty-data parsing, CRM integration, API design, minute-level operation.

### laravel-login-boe — the AI automation

Unattended access to portals that **have no API and do have captchas**.

- Headless Chrome over CDP for real sessions.
- Captchas solved by a vision model (**DeepSeek**).
- **Human fallback** through a tokenised temporary form delivered by email.
- 2FA codes retrieved over **IMAP**.

**Demonstrates:** browser automation, AI applied with graceful degradation, credential and session handling.

### FotocasaPro — the anti-corruption layer

Shields the rest of the product from a third-party API with an unstable contract.

- 13 own endpoints under `/api/v1`.
- Transactional writes that include the external call.
- TTL caching and per-endpoint latency measurement.

**Demonstrates:** contract design, transactional consistency, the judgement to keep the provider out of the domain.

---

## 4. Competency → evidence matrix

This is the table to keep at hand in an interview: every competency is backed by concrete code.

| Competency | Where it is demonstrated |
|---|---|
| Third-party API integration | Datum (8 APIs), b24 (8 portals + CRM), FotocasaPro (Inmofactory) |
| Scraping and browser automation | Datum (BOE over HTTP + Social Security via Browsershot), login-boe (Chrome CDP) |
| Modelling on legacy schemas | Datum (2 connections, 22 models), b24 (3 connections) |
| Async processing and scheduling | Datum (11 jobs, scheduler), b24 (every minute), login-boe (daily cleanup) |
| Performance: caching, subqueries, pagination | Datum (TTL, aggregates, fast-paginate), FotocasaPro (cache + benchmark) |
| Security: RBAC, throttling, encryption | Datum (17 policies, key rotation), login-boe (credential encryption) |
| AI applied to a real problem | login-boe (DeepSeek + human fallback) |
| Designing own APIs | b24 (35 endpoints), FotocasaPro (13), Datum (5) |
| Quality: tests, static analysis | Datum (17 tests, PHPStan 5), login-boe (6 unit tests) |
| Observability and alerting | Datum (channels + email on failure), b24 (email log handler) |

---

## 5. How to use it when applying

- **General backend role**: send this index + the Datum sheet. It is the most complete.
- **Integrations / API role**: index + b24, and mention FotocasaPro as an anti-corruption layer example.
- **Data, scraping or AI role**: index + laravel-login-boe. The human fallback usually starts the best conversation.
- **Spanish-speaking process**: use the `FICHA-TECNICA-*.md` sheets.

---

## 6. Usage note

- Metrics are a **snapshot of the repository** at the time each sheet was written. Re-validate before sending.
- The sheets published here omit the internal notes on technical debt that existed in the original drafts: that material is for internal use, not for a recruiter.
- If you are asked about something that is not in the sheet, **do not improvise**: each document's verification section says exactly which file holds the evidence.
