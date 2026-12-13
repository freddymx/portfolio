# Portafolio técnico — Backend

> Índice de las fichas técnicas del portfolio. Cada proyecto tiene una ficha **backend en español** y su **versión en inglés**.
> Todas las cifras fueron verificadas contra el código, no estimadas.
>
> English version of this index: [PORTFOLIO-EN.md](./TECHNICAL-SHEET-SUBASTAFACIL-EN.md)

---

## 1. Posicionamiento

Backend engineer con foco en **PHP/Laravel**, integración de sistemas y pipelines de datos. Los cuatro proyectos comparten un mismo patrón: **fuentes externas desordenadas → normalización → persistencia → servicio a otros sistemas**.

Si tuviera que resumirlo en una línea para un reclutador:

> “Construyo backends que se entienden con terceros que no están de acuerdo entre sí: portales sin API, esquemas heredados, captchas, emails y CRMs.”

---

## 2. Los cuatro proyectos

| Proyecto | Qué es | Stack clave | Escala | Ficha |
|---|---|---|---|---|
| **Datum** | Plataforma de gestión de subastas judiciales: ingesta, enriquecimiento, valoración y publicación multi-portal | Laravel 11 · MySQL ×2 · Filament 3 | 307 archivos / ~35.5k líneas / 326 commits | [ES](./FICHA-TECNICA-DATUM-BACKEND.md) · [EN](./DATUM-TECHNICAL-SHEET-BACKEND-EN.md) |
| **b24** | Hub de integración entre 8 portales inmobiliarios, email y Bitrix24 | Laravel 11 · IMAP · MySQL ×3 | 71 archivos / 9.197 líneas / 246 commits | [ES](./FICHA-TECNICA-B24-BACKEND.md) · [EN](./TECHNICAL-SHEET-B24-BACKEND-EN.md) |
| **laravel-login-boe** | Automatización de login y sesiones en portales sin API, con IA y fallback humano | Laravel 12 · Chrome CDP · DeepSeek · IMAP | 30 archivos / 4.085 líneas / 147 commits | [ES](./FICHA-TECNICA-LARAVEL-LOGIN-BOE-BACKEND.md) · [EN](./TECHNICAL-SHEET-LARAVEL-LOGIN-BOE-BACKEND-EN.md) |
| **FotocasaPro** | Capa anticorrupción sobre la API de Inmofactory (contrato propio `/api/v1`) | Laravel 11 · MySQL · Pest | 25 archivos / 2.953 líneas / 12 commits | [ES](./FICHA-TECNICA-FOTOCASAPRO-BACKEND.md) · [EN](./TECHNICAL-SHEET-FOTOCASAPRO-BACKEND-EN.md) |

*Versión general (producto, no solo backend) de Datum: [FICHA-TECNICA-DATUM.md](./FICHA-TECNICA-DATUM.md)*

---

## 3. Pitch por proyecto

### Datum — el proyecto de referencia

Plataforma completa: descarga las subastas del BOE, las enriquece con Catastro, INE y el Ministerio de Vivienda, calcula valor de mercado y **publica cada inmueble en tres portales de forma idempotente**.

- Modela el dominio sobre un **esquema heredado de dos conexiones MySQL** sin migrar datos.
- Pipeline completo: ingesta → normalización → valoración → publicación → seguimiento.
- La ficha backend es la más profunda: jobs, scheduler, cache, seguridad y testing.

**Demuestra:** arquitectura de servicios, integración múltiple, persistencia legada, operación en producción.

### b24 — el hub de integración

Ocho portales inmobiliarios que **solo notifican por email**. El sistema los convierte en leads estructurados dentro de Bitrix24.

- Un servicio por proveedor con interfaz común y regex de referencia centralizadas.
- Campos personalizados del CRM encapsulados en enums tipados.
- **35 endpoints** REST sobre leads, prospectos, contactos, Excel y Drive.

**Demuestra:** parsing de datos sucios, integración con CRM, diseño de API, operación cada minuto.

### laravel-login-boe — la automatización con IA

Acceso desatendido a portales que **no tienen API y tienen captcha**.

- Chrome headless con CDP para sesiones reales.
- Captcha resuelto por modelo de visión (**DeepSeek**).
- **Fallback humano** por formulario temporal con token enviado por email.
- Códigos 2FA recuperados por **IMAP**.

**Demuestra:** automatización de navegador, IA aplicada con degradación elegante, manejo de credenciales y sesiones.

### FotocasaPro — la capa anticorrupción

Aísla al resto del producto de una API de terceros con contrato inestable.

- 13 endpoints propios bajo `/api/v1`.
- Escrituras transaccionales que incluyen la llamada externa.
- Cache con TTL y latencia medida por endpoint.

**Demuestra:** diseño de contratos, consistencia transaccional, criterio para no filtrar el proveedor al dominio.

---

## 4. Matriz de competencias → evidencia

Esta tabla es la que conviene tener a mano en una entrevista: cada competencia está respaldada por código concreto.

| Competencia | Dónde se demuestra |
|---|---|
| Integración de APIs de terceros | Datum (8 APIs), b24 (8 portales + CRM), FotocasaPro (Inmofactory) |
| Scraping y automatización de navegador | Datum (BOE HTTP + Seguridad Social con Browsershot), login-boe (Chrome CDP) |
| Modelado sobre esquemas heredados | Datum (2 conexiones, 22 modelos), b24 (3 conexiones) |
| Procesamiento asíncrono y scheduling | Datum (11 jobs, scheduler), b24 (cada minuto), login-boe (limpieza diaria) |
| Rendimiento: cache, subqueries, paginación | Datum (TTL, agregados, fast-paginate), FotocasaPro (cache + benchmark) |
| Seguridad: RBAC, throttling, cifrado | Datum (17 policies, rotación de clave), login-boe (cifrado de credenciales) |
| IA aplicada a un problema real | login-boe (DeepSeek + fallback humano) |
| Diseño de APIs propias | b24 (35 endpoints), FotocasaPro (13), Datum (5) |
| Calidad: tests, análisis estático | Datum (17 tests, PHPStan 5), login-boe (6 unitarios) |
| Observabilidad y alertas | Datum (canales + email en fallo), b24 (handler de logs por email) |

---

## 5. Cómo usarlo para postular

- **Oferta backend genérica**: mandá este índice + la ficha de Datum. Es la más completa.
- **Oferta de integraciones / APIs**: índice + b24, y mencioná FotocasaPro como ejemplo de capa anticorrupción.
- **Oferta con datos, scraping o IA**: índice + laravel-login-boe. El fallback humano suele generar la mejor conversación.
- **Proceso en inglés**: usá las fichas `TECHNICAL-SHEET-*.md`. El índice conviene traducirlo o resumirlo en el cuerpo del mensaje.

---

## 6. Advertencia de uso

- Las métricas son una **foto del repositorio** al momento de redactar cada ficha. Revalidá antes de enviar.
- Las fichas en español publicadas aquí **no incluyen** la sección interna de deudas técnicas que existía en los borradores originales: esas notas son material de trabajo, no material para el reclutador.
- Si te preguntan por algo que no está en la ficha, **no improvises**: la sección de verificación de cada documento dice en qué archivo está la evidencia.
