# Portafolio — Alfredo Pineda

**Backend engineer. PHP/Laravel. Más de 20 años construyendo software para internet y aplicaciones empresariales.**

[Sitio web](https://freddymx.github.io/portfolio/) · [Read this in English (README.md)](README.md)

Este repositorio es la documentación pública de dos cuerpos de trabajo:

| | Proyecto | Qué es |
| --- | --- | --- |
| **Personal** | **[Bolus](https://github.com/freddymx/bolus-project)** | Un compañero para la diabetes local-first construido con IA, por un desarrollador que lleva 40 años con diabetes tipo 1. Tres superficies: app móvil nativa, aplicación de escritorio y un asistente de voz en un ESP32-S3. |
| **Profesional** | **SubastaFacil** | Los backends de una plataforma de subastas judiciales: ingesta desde el Boletín Oficial del Estado, enriquecimiento, valoración, publicación multi-portal y un hub de integraciones que convierte el correo de los portales en leads de CRM. Cuatro backends en producción. |

Los dos se apoyan en la misma disciplina: **el motor calcula, el modelo explica**.

---

## Bolus — la IA como capa, no como producto

Soy una persona con diabetes tipo 1 y la llevo desde hace 40 años. La diabetes no es un problema de datos: es un problema de decisiones, y hace las mismas preguntas varias veces al día.

Así que construí la herramienta que me hubiera servido, y usé IA exactamente donde de verdad ayuda:

- **Los valores clínicos son código, no prompts.** Tiempo en rango, tendencia, impacto del bolo, efectividad del objetivo y urgencia de los avisos son código determinista con tests. El modelo los explica y responde preguntas abiertas; nunca calcula una dosis ni decide si un periodo ha mejorado.
- **Local-first, con el modelo dentro.** La inferencia puede correr en tu propio hardware sobre un endpoint compatible con OpenAI (LM Studio, Lemonade, llama.cpp). El paciente consulta su propia instancia de RAG, con su propia clave. La app no distribuye corpus ni claves.
- **Primero las urgencias.** El asistente lleva en toda conversación la frase de que explica y acompaña pero no decide, y de que ante una urgencia sigues tu pauta y pidas ayuda.
- **Evidencia antes que opinión.** El asistente contrasta lo que dice tu sensor con lo que dice tu propia bibliografía, y te dice cuál es cuál.

La parte reutilizable es open source y está en Packagist: **[ai-kit](https://github.com/freddymx/ai-kit-core)**, un kit de RAG para Laravel — [core](https://github.com/freddymx/ai-kit-core), [ui-livewire](https://github.com/freddymx/ai-kit-ui-livewire), [filament](https://github.com/freddymx/ai-kit-filament). 225 tests, todos offline, sin claves de API.

→ [Documentación completa de Bolus](https://github.com/freddymx/bolus-project)

---

## SubastaFacil — el trabajo profesional

Las subastas judiciales españolas se publican en un formato pensado para la consulta manual, y los portales que las reciben no tienen una API uniforme. Estos cuatro backends convierten ese ruido en un pipeline:

```
BOE → ingesta → enriquecimiento (Catastro · INE · Vivienda) → valoración → tres portales → CRM
```

| Proyecto | Qué es | Stack | Escala | Ficha |
| --- | --- | --- | --- | --- |
| **Datum** | La plataforma completa: ingesta, enriquecimiento, valoración y publicación multi-portal idempotente, con cuatro paneles Filament separados por rol. | Laravel 11 · Filament 3 · MySQL ×2 | 326 commits · ~35.500 líneas | [ES](docs/FICHA-TECNICA-DATUM-BACKEND.md) · [EN](docs/DATUM-TECHNICAL-SHEET-BACKEND-EN.md) |
| **b24** | Hub de integraciones: ocho portales inmobiliarios que solo notifican por correo se convierten en leads estructurados en Bitrix24, detrás de una API REST unificada. | Laravel 11 · IMAP · MySQL ×3 | 246 commits · 9.197 líneas | [ES](docs/FICHA-TECNICA-B24-BACKEND.md) · [EN](docs/TECHNICAL-SHEET-B24-BACKEND-EN.md) |
| **laravel-login-boe** | Sesiones desatendidas en portales sin API y con captcha: sesiones de navegador reales, modelo de visión sobre el captcha, fallback humano por correo y 2FA por IMAP. | Laravel 12 · Chrome CDP · DeepSeek | 147 commits · 4.085 líneas | [ES](docs/FICHA-TECNICA-LARAVEL-LOGIN-BOE-BACKEND.md) · [EN](docs/TECHNICAL-SHEET-LARAVEL-LOGIN-BOE-BACKEND-EN.md) |
| **FotocasaPro** | Capa anticorrupción sobre una API de terceros con contrato inestable, detrás de un contrato propio versionado. | Laravel 11 · MySQL · Pest | 12 commits · 2.953 líneas | [ES](docs/FICHA-TECNICA-FOTOCASAPRO-BACKEND.md) · [EN](docs/TECHNICAL-SHEET-FOTOCASAPRO-BACKEND-EN.md) |

La ficha general de producto de Datum está en [español](docs/FICHA-TECNICA-DATUM.md).

El índice que une los cuatro, con el pitch por proyecto y la matriz de competencias: [ES](docs/FICHA-TECNICA-SUBASTAFACIL.md) · [EN](docs/TECHNICAL-SHEET-SUBASTAFACIL-EN.md).

### Qué demuestra el trabajo profesional

| Competencia | Evidencia |
| --- | --- |
| Integración de APIs de terceros | Datum (8 APIs), b24 (8 portales + CRM), FotocasaPro (Inmofactory) |
| Scraping y automatización de navegador | Datum (BOE HTTP + Browsershot), laravel-login-boe (Chrome sobre CDP) |
| Modelado sobre esquemas heredados | Datum (2 conexiones, 41 modelos), b24 (3 conexiones) |
| Procesamiento asíncrono y scheduling | Datum (11 jobs de cola + scheduler), b24 (cada minuto) |
| Rendimiento: caché, subqueries, paginación | Datum (TTL, agregados, fast-paginate), FotocasaPro (caché + benchmark) |
| Seguridad: RBAC, throttling, cifrado | Datum (17 policies, rotación de clave), login-boe (credenciales cifradas) |
| IA aplicada a un problema real | login-boe (modelo de visión + fallback humano), Bolus (asistente RAG, inferencia local) |
| Diseño de APIs propias | b24 (35 endpoints), FotocasaPro (13), Datum (5) |

### Una nota sobre estos proyectos

Son sistemas en producción de una empresa en la que trabajo. **Los repositorios son privados** y aquí se publica la arquitectura, el stack, las métricas y el razonamiento: sin credenciales, sin datos de clientes y sin hosts internos. Las métricas son una foto de cada repositorio en el momento de redactar su ficha: revalídalas antes de citarlas en un CV.

---

## Stack

PHP 8.2–8.5 · Laravel 11–13 · Livewire 3/4 · Filament 3/5 · MySQL 8 · PostgreSQL + pgvector · SQLite · Redis · queues & scheduler · Sanctum · Spatie permissions · PHPStan · Pest/PHPUnit · Laravel AI SDK · RAG · tool calling · inferencia local (LM Studio, Lemonade) · NativePHP mobile · ESP32-S3 · C++/LVGL · Docker · Podman · Linux · Git

## Open source

| Repositorio | Qué es |
| --- | --- |
| [ai-kit-core](https://github.com/freddymx/ai-kit-core) | Motor RAG para Laravel: ingesta, troceado, extracción, recuperación vectorial (SQLite-vec o pgvector), agentes sobre el SDK oficial de Laravel AI, API HTTP con claves acotadas, servidor MCP. |
| [ai-kit-ui-livewire](https://github.com/freddymx/ai-kit-ui-livewire) | El componente de chat: streaming sobre SSE, citas de fuente, historial de conversación. Sin paso de build. |
| [ai-kit-filament](https://github.com/freddymx/ai-kit-filament) | El panel de administración: bases de conocimiento, ingesta, inspección de fragmentos, dashboard de tokens y coste. |
| [laravel-tackle](https://github.com/freddymx/laravel-tackle) | Una capa de runtime que permite a los agentes de IA operar dentro de una aplicación Laravel, con los límites de seguridad aplicados por el framework. |

## Aviso médico

Bolus es un proyecto personal, **no un dispositivo médico**. No ha sido validado, certificado ni revisado por ninguna autoridad sanitaria, y no sustituye el consejo médico profesional ni tu propio protocolo de diabetes. La IA de Bolus explica y acompaña; nunca decide dosis. Ante una urgencia, sigue tu propia pauta y llama a emergencias.

## Publicar el sitio

El sitio vive en \`site/\` en la rama \`main\` y se publica en la rama \`gh-pages\`, que es la que sirve GitHub Pages:

\`\`\`bash
./publish.sh "mensaje"
\`\`\`

## Licencia

Documentación y sitio: MIT — ver [LICENSE](LICENSE). Las aplicaciones de SubastaFacil no se distribuyen bajo esta licencia.
