# Portfolio — Alfredo Pineda

**Backend engineer. PHP/Laravel. More than 20 years building software for the internet and enterprise applications.**

[Live site](https://freddymx.github.io/portfolio/) · [Read in Spanish (README.es.md)](README.es.md)

This repository is the public documentation of two bodies of work:

| | Project | What it is |
| --- | --- | --- |
| **Personal** | **[Bolus](https://github.com/freddymx/bolus-project)** | A local-first diabetes companion built with AI, by a developer living with type 1 diabetes for 40 years. Three surfaces: native mobile app, desktop app and a voice assistant on an ESP32-S3. |
| **Professional** | **SubastaFacil** | The backend systems behind a judicial auctions platform: ingestion from the Spanish Official State Gazette, enrichment, valuation, multi-portal publication and an integration hub that turns portal e-mail into CRM leads. Four production backends. |

Both are grounded in the same discipline: **the engine calculates, the model explains**.

---

## Bolus — AI as a layer, not as the product

I am a person with type 1 diabetes, and I have lived with it for 40 years. Diabetes is not a data problem: it is a decision-making problem, and it asks the same questions dozens of times a day.

So I built the tool I wished I had, and used AI exactly where it genuinely helps:

- **Clinical values are code, not prompts.** Time in range, trend, bolus impact, target effectiveness and alert urgency are deterministic code with tests. The model explains them and answers open questions; it never computes a dose and never decides whether a period improved.
- **Local-first, model included.** Inference can run on your own hardware over an OpenAI-compatible endpoint (LM Studio, Lemonade, llama.cpp). The patient queries their own RAG instance, with their own key. The app ships no corpus and no key.
- **Emergency-first.** The assistant carries, in every conversation, the line that it explains and accompanies but does not decide, and that in an emergency you follow your own protocol and call for help.
- **Evidence before opinion.** The assistant contrasts what your sensor says with what your own literature says, and tells you which is which.

The reusable part is open source and published on Packagist: **[ai-kit](https://github.com/freddymx/ai-kit-core)**, a RAG toolkit for Laravel — [core](https://github.com/freddymx/ai-kit-core), [ui-livewire](https://github.com/freddymx/ai-kit-ui-livewire), [filament](https://github.com/freddymx/ai-kit-filament). 225 tests, all offline, no API keys needed in CI.

→ [Full documentation of Bolus](https://github.com/freddymx/bolus-project)

---

## SubastaFacil — the professional body of work

Spanish judicial auctions are published in a format meant for manual reading, and the portals that receive them have no uniform API. These four backends turn that mess into a pipeline:

```
BOE → ingestion → enrichment (Catastro · INE · Housing) → valuation → three portals → CRM
```

| Project | What it is | Stack | Scale | Sheet |
| --- | --- | --- | --- | --- |
| **Datum** | The complete platform: ingestion, enrichment, valuation and idempotent multi-portal publication, with four role-separated Filament panels. | Laravel 11 · Filament 3 · MySQL ×2 | 326 commits · ~35,500 lines | [ES](docs/FICHA-TECNICA-DATUM-BACKEND.md) · [EN](docs/DATUM-TECHNICAL-SHEET-BACKEND-EN.md) |
| **b24** | Integration hub: eight property portals that only notify by e-mail become structured leads in Bitrix24, behind a unified REST API. | Laravel 11 · IMAP · MySQL ×3 | 246 commits · 9,197 lines | [ES](docs/FICHA-TECNICA-B24-BACKEND.md) · [EN](docs/TECHNICAL-SHEET-B24-BACKEND-EN.md) |
| **laravel-login-boe** | Unattended sessions on portals with no API and a captcha: real browser sessions, vision model on the captcha, human fallback by e-mail, 2FA over IMAP. | Laravel 12 · Chrome CDP · DeepSeek | 147 commits · 4,085 lines | [ES](docs/FICHA-TECNICA-LARAVEL-LOGIN-BOE-BACKEND.md) · [EN](docs/TECHNICAL-SHEET-LARAVEL-LOGIN-BOE-BACKEND-EN.md) |
| **FotocasaPro** | Anti-corruption layer over a third-party API with an unstable contract, behind our own versioned contract. | Laravel 11 · MySQL · Pest | 12 commits · 2,953 lines | [ES](docs/FICHA-TECNICA-FOTOCASAPRO-BACKEND.md) · [EN](docs/TECHNICAL-SHEET-FOTOCASAPRO-BACKEND-EN.md) |

A general product sheet for Datum is available in [Spanish](docs/FICHA-TECNICA-DATUM.md).

The index that ties the four together, with the pitch per project and the skills matrix: [ES](docs/FICHA-TECNICA-SUBASTAFACIL.md) · [EN](docs/TECHNICAL-SHEET-SUBASTAFACIL-EN.md).

### What the professional work demonstrates

| Capability | Evidence |
| --- | --- |
| Third-party API integration | Datum (8 APIs), b24 (8 portals + CRM), FotocasaPro (Inmofactory) |
| Scraping and browser automation | Datum (BOE HTTP + Browsershot), laravel-login-boe (Chrome over CDP) |
| Modelling over legacy schemas | Datum (2 connections, 41 models), b24 (3 connections) |
| Async processing and scheduling | Datum (11 queue jobs + scheduler), b24 (every minute) |
| Performance: cache, subqueries, pagination | Datum (TTL, aggregates, fast-paginate), FotocasaPro (cache + benchmark) |
| Security: RBAC, throttling, encryption | Datum (17 policies, key rotation), login-boe (encrypted credentials) |
| AI applied to a real problem | login-boe (vision model + human fallback), Bolus (RAG assistant, local inference) |
| Own API design | b24 (35 endpoints), FotocasaPro (13), Datum (5) |

### A note on these projects

They are production systems belonging to a company I work for. **The repositories are private**, and what is published here is the architecture, the stack, the metrics and the reasoning — no credentials, no customer data, no internal hosts. The metrics are a snapshot of each repository at the time the sheet was written; re-validate them before quoting them in a CV.

---

## Stack

PHP 8.2–8.5 · Laravel 11–13 · Livewire 3/4 · Filament 3/5 · MySQL 8 · PostgreSQL + pgvector · SQLite · Redis · queues & scheduler · Sanctum · Spatie permissions · PHPStan · Pest/PHPUnit · Laravel AI SDK · RAG · tool calling · local inference (LM Studio, Lemonade) · NativePHP mobile · ESP32-S3 · C++/LVGL · Docker · Podman · Linux · Git

## Open source

| Repository | What it is |
| --- | --- |
| [ai-kit-core](https://github.com/freddymx/ai-kit-core) | RAG engine for Laravel: ingestion, chunking, extraction, vector retrieval (SQLite-vec or pgvector), agents on the official Laravel AI SDK, scoped-key HTTP API, MCP server. |
| [ai-kit-ui-livewire](https://github.com/freddymx/ai-kit-ui-livewire) | The chat component: streaming over SSE, source citations, conversation history. No build step. |
| [ai-kit-filament](https://github.com/freddymx/ai-kit-filament) | The admin panel: knowledge bases, ingestion, chunk inspection, token and cost dashboard. |
| [laravel-tackle](https://github.com/freddymx/laravel-tackle) | A runtime layer that lets AI agents operate inside a Laravel application, with safety boundaries enforced by the framework. |

## Medical disclaimer

Bolus is a personal project, **not a medical device**. It has not been validated, certified or reviewed by any health authority, and it does not replace professional medical advice or your own diabetes protocol. The AI in Bolus explains and accompanies; it never decides medication doses. In an emergency, follow your own protocol and call your emergency services.

## Publishing the site

The site lives in `site/` on the \`main\` branch and is published to the \`gh-pages\` branch, which is what GitHub Pages serves:

\`\`\`bash
./publish.sh "mensaje"
\`\`\`

## License

Documentation and site: MIT — see [LICENSE](LICENSE). The SubastaFacil applications are not distributed under this license.
