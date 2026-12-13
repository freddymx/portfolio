# FotocasaPro — Capa de integración (API intermedia) sobre Inmofactory

> Ficha técnica para CV, **orientación backend**. Verificada contra el repo `fotocasapro` (12 commits).
> Ver también: `FICHA-TECNICA-DATUM-BACKEND.md` · `FICHA-TECNICA-B24-BACKEND.md` · English: `TECHNICAL-SHEET-FOTOCASAPRO-BACKEND-EN.md`

---

## 1. Posicionamiento

API intermedia que **normaliza y sirve** los datos de propiedades y leads de Inmofactory (Fotocasa Pro), aislando al resto del ecosistema de los cambios del proveedor y exponiendo un contrato propio en `/api/v1`.

**Frase para el CV:**
> Backend de una capa anticorrupción (anti-corruption layer) sobre una API de terceros: contrato propio, sincronización y reportes.

---

## 2. Stack

| Área | Tecnología |
|---|---|
| Framework | Laravel 11.31, PHP 8.2+ |
| Persistencia | MySQL + SQLite (tests), `DB::transaction` en escrituras |
| API | REST `/api/v1`, respuestas JSON forzadas por middleware |
| Integración | Inmofactory / Fotocasa Pro vía `Http` client con Bearer token |
| Observabilidad | `Benchmark::measure`, `Http::recorded`, logging por endpoint |
| Testing | Pest instalado (sin suite implementada) |

---

## 3. Qué resuelve

El proveedor expone varias APIs con contratos distintos (`/api/property`, `/api/v2/property/{id}`, `/api/publication/property`, `/api/v2/ads`). Consumirlas directamente desde cada cliente genera acoplamiento y lógica repetida.

El proyecto actúa como **middleware HTTP**: consulta, normaliza, persiste y sirve un contrato estable.

- **Propiedades**: publicadas, no publicadas, por mes/año, conteo mensual, CRUD completo.
- **Leads**: listado general y últimos leads.
- **Sincronización**: comandos `sync-properties` y `clean-properties` para conciliar la BD local con el proveedor.
- **Estados tipados**: `published`, `ended`, `cancelled`, `error`, `archived`.

---

## 4. Arquitectura

```
app/
├── Http/Controllers/API/   # PropertyController, LeadsController
├── Services/               # FotocasaApiService, ApiResponseFormatter
├── Models/                 # Property, Publicacion, PublicationQuery,
│                           # Agencia, Inmobiliaria, Inmuebles_boe, Lotes_boe,
│                           # Subastas_boe, User
├── Console/Commands/       # SyncProperties, CleanProperties
├── Enums/                  # PropertyStatusEnum, FotocasaResponseEnum
├── Helpers/ApiResponse.php # respuesta uniforme
└── Http/Middleware/        # EnsureJsonResponse, ForceJsonResponse, ApiKeyMiddleware
```

Decisiones técnicas:

- **Un único servicio de proveedor** (`FotocasaApiService`) concentra endpoints, headers y cache; el controlador no conoce URLs.
- **Formateo de respuesta centralizado** (`ApiResponseFormatter` + `ApiResponse`), para que todos los endpoints devuelvan la misma estructura.
- **Escrituras transaccionales**: crear, actualizar y borrar propiedad pasan por `DB::transaction`, incluyendo la llamada al proveedor.
- **Cache con TTL por endpoint** y medición de latencia con `Benchmark::measure` + `Http::recorded` para diagnosticar el coste real de cada llamada.
- **Middleware `EnsureJsonResponse`** que garantiza JSON incluso en errores.

---

## 5. Retos técnicos

1. **Contrato inestable de terceros**: se aisló detrás de un servicio con endpoints versionados (`v2`), de modo que un cambio del proveedor toca un solo archivo.
2. **Consistencia entre la API externa y la BD local**: las escrituras son transaccionales y la sincronización es explícita (`sync-properties`), no implícita en cada request.
3. **Respuestas heterogéneas**: normalización en un formateador único, con códigos y estructura predecibles.
4. **Diagnóstico de latencia**: instrumentación con `Benchmark` y `Http::recorded` por endpoint, más cache selectiva.

---

## 6. Métricas

| Métrica | Valor |
|---|---|
| Archivos PHP | 25 |
| Líneas de PHP | 2.953 |
| Modelos | 9 |
| Servicios | 2 |
| Endpoints `/api/v1` | 13 |
| Comandos | 2 |
| Migraciones | — (lee del esquema de Datum) |
| Commits | 12 |

---

## 7. Bullets para el CV

- Construí una **capa anticorrupción** sobre la API de Inmofactory/Fotocasa Pro: un contrato propio en `/api/v1` que aísla al resto del sistema de los cambios del proveedor.
- Implementé **13 endpoints** de propiedades y leads con formateo de respuesta unificado, paginación por período y conteos mensuales.
- Aseguré **consistencia transaccional** entre la API externa y la base local en las operaciones de alta, edición y baja.
- Instrumenté las llamadas salientes con **medición de latencia y cache por endpoint**, reduciendo el coste de integración.
- Automaticé la conciliación de datos con **dos comandos de sincronización y limpieza**.

---

## 8. Frase de impacto

> “Aislé al resto del producto de una API de terceros con contrato inestable, exponiendo un `/api/v1` propio, testeable y con latencia medida.”

---

## 10. Verificación

| Afirmación | Evidencia |
|---|---|
| 13 endpoints `/api/v1` | `routes/api.php` |
| Servicio único de proveedor | `app/Services/FotocasaApiService.php` |
| Endpoints v2 del proveedor | `app/Services/FotocasaApiService.php` (`/api/v2/property`, `/api/v2/ads`) |
| Formateo unificado | `app/Services/ApiResponseFormatter.php`, `app/Helpers/ApiResponse.php` |
| Transacciones | `app/Http/Controllers/API/PropertyController.php` (`DB::transaction`) |
| Instrumentación | `Benchmark::measure`, `Http::recorded` en `FotocasaApiService` |
| Comandos de sync | `app/Console/Commands/{SyncProperties,CleanProperties}.php` |
| Estados | `app/Enums/PropertyStatusEnum.php` |
