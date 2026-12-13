# Datum — Ficha técnica (orientación Backend)

> Documento para CV, **enfocado en backend**. Todo lo afirmado se verificó contra el código de la rama `main`. Al final hay una tabla que mapea cada afirmación a su archivo, para que puedas defenderlo en una entrevista.
> Versión general del proyecto: `docs/FICHA-TECNICA-DATUM.md` · Versión en inglés: `docs/DATUM-TECHNICAL-SHEET-BACKEND-EN.md`

---

## 1. Posicionamiento (una línea)

Backend de una plataforma de subastas judiciales: **ingesta de fuentes externas, normalización de datos sucios, valoración automática y publicación idempotente en portales**, sobre Laravel 11 y MySQL con un esquema heredado de dos conexiones.

**Frase para el encabezado del CV:**
> Backend engineer especializado en Laravel/PHP: diseño de servicios de integración, procesamiento asíncrono y pipelines de datos sobre esquemas heredados.

---

## 2. Stack backend

| Área | Tecnología |
|---|---|
| Lenguaje | PHP 8.2+ (`declare(strict_types=1)` en código nuevo) |
| Framework | Laravel 11.57 (kernels y providers explícitos, estructura Laravel 10) |
| Persistencia | MySQL 8, **dos conexiones** (`mysql` + `subastafacil_db`), SQLite in-memory en tests |
| Asincronía | Queue driver `database` (SQS disponible en config), 11 jobs |
| Scheduler | `app/Console/Kernel.php` + `routes/console.php`, cron expressions propias |
| HTTP clients | Guzzle 7 y `Illuminate\Support\Http` (15 archivos con llamadas salientes) |
| Automatización de navegador | `spatie/browsershot` (scraping con sesión y cookies) |
| Auth API | Laravel Sanctum + `ApiKeyMiddleware` propio |
| RBAC | `spatie/laravel-permission` + 17 policies |
| Multimedia | `spatie/laravel-medialibrary` |
| Calidad | PHPUnit 10, PHPStan + Larastan nivel 5, Laravel Pint |
| Observabilidad | Canales de log dedicados, `log-viewer`, event subscriber de actividad |

---

## 3. Arquitectura

### 3.1 Capas

```
app/
├── Http/Controllers/    # 9 controladores finos
├── Services/            # 14 servicios: integración + lógica de publicación
├── Jobs/                # 11 jobs (varios ShouldBeUnique)
├── Console/Commands/    # 23 comandos Artisan, mayoría con --dry-run
├── Models/              # 41 modelos Eloquent
├── Policies/            # 17 policies
├── Support/             # Value Objects: ReferenceCode, ReferenciaSubasta
├── Helpers/             # RCHelper (Catastro), DataHelper, FileHelper, TemplateDesc
├── Enums/               # ServiceType, AlertTypeEnum, InmofactoryResponseCode
├── Events/ Listeners/   # SubastaStateChecked + ActivityLogEventSubscriber
└── Utils/               # HttpErrors (catálogo de códigos HTTP)
```

**Convención:** el controlador valida y delega; la lógica de negocio vive en servicios; los procesos largos van a jobs; los procesos operativos repetibles son comandos idempotentes. `PublicacionService` (1.200+ líneas) es el núcleo del dominio y el punto donde convergen portales, referencias y datos del inmueble.

### 3.2 Modelo de datos sobre esquema heredado

El sistema **no reescribió la base de datos**: convive con el esquema del producto anterior.

- Conexión `subastafacil_db`: **22 modelos Eloquent mapeados a tablas ya pobladas** (`inmuebles_boe`, `lotes_boe`, `subastas_boe`, `pujas_boe`, `ordenes_puja`, `provincias`, `municipios`, `agencias`, `representados`).
- Conexión `mysql`: tablas propias del producto nuevo (usuarios, publicaciones, intereses, newsletter, alertas, prospectos).
- Restricciones del legado manejadas explícitamente: `$timestamps = false`, claves primarias no convencionales (`id_inmueble_boe`, `id_lote_boe`), nomenclatura en español y relaciones resueltas con `hasOneThrough` cuando no existe FK directa.
- `protected $with` en los modelos principales para forzar eager loading y evitar N+1 en listados.
- **32 definiciones** de índices, claves únicas y foráneas declaradas en migraciones.

### 3.3 Value Objects de dominio

- `ReferenceCode`: formato `{id_inmueble_boe}-{sufijo_agencia}`. Encapsula `create`, `parse`, `isValid`, `equals`, normalización de ID y sufijo. Evita que el formato de código de publicación se replique como strings sueltos por el código.
- `ReferenciaSubasta`: parseo y resolución de la referencia de subasta a su inmueble.

---

## 4. Ingesta de datos externos

### 4.1 BOE (subastas judiciales)

- `ApiService`: cliente Guzzle con `base_uri`, timeout de 30 s, `Sleep` de 1 s entre llamadas para no saturar la fuente y traducción de `ClientException` / `ConnectException` a estructuras de error con log del status y body.
- `BoeSubastaService`: scraper HTTP en tres pasos para obtener la **fecha de conclusión** — POST de formulario a `subastas_ava.php`, extracción del `idBus` por regex, GET a `detalleSubasta.php`, parseo del HTML con `html_entity_decode` + regex tolerante. Falla de forma controlada (`null`) y registra contexto estructurado.

### 4.2 Seguridad Social (segunda fuente de subastas)

- `ImportTask` (job de hasta **1 hora**): navega `w6.seg-social.es`, **mantiene sesión con cookie jar**, recorre **34 páginas** de resultados y normaliza la información.
- Implementa `ShouldQueue` + `ShouldBeUnique`, con `maxRetries = 3`, control de intentos y `failed()`.
- Usa Browsershot para las partes del flujo que requieren ejecución de JavaScript.

### 4.3 Enriquecimiento

| Fuente | Aporte | Implementación |
|---|---|---|
| Catastro | referencia, superficie, año, coordenadas | `RCHelper` con `DOMDocument`/`DOMXPath` |
| Catastro (RC) | superficie desde referencia catastral | `SurfaceRCService` |
| Texto libre | superficie inferida de la descripción | `SurfaceTextService` |
| Descripciones | habitaciones y baños desde lenguaje natural (incluye números escritos en letras) | `PropertyCharacteristicsExtractorService` |
| INE | renta neta per cápita por municipio (indicador 284048) | `INERentaService` con cache de 24 h y dataset municipal externo |
| MIVAU | precio de alquiler por municipio | `MinisterioViviendaService`, CSV importado **en streaming** |
| Idealista | valoración de mercado | comando `idealistaValue` + controlador dedicado |
| Nominatim / Yandex | geocoding y mapas estáticos | helpers y vistas |

---

## 5. Procesamiento asíncrono

### 5.1 Jobs (11)

Patrones aplicados de forma consistente:

- **`ShouldBeUnique`** en los jobs que no deben solaparse (`ImportTask`, `ProcessExcelIdJob`, `ActualizarReferenciasJob`, `ImportInmofactoryPropertiesJob`).
- **Reintentos y timeouts explícitos** por job: `tries`, `timeout` (hasta 3600 s en importaciones), `failed()` con notificación y log.
- **Transacciones** en los jobs de actualización masiva (`ActualizarCarterasJob`, `ActualizarReferenciasJob`).
- Jobs de negocio: detección de nuevas pujas, comprobación de estado de subasta, importación de propiedades, sincronización de prospectos, campañas de newsletter y cierre de campaña.

### 5.2 Scheduler

- Tareas con `withoutOverlapping()` y ventanas de expiración, salida a logs por tarea y **notificación por email en éxito o fallo**.
- Cron expressions personalizadas (`0 10,16 * * 1,3,5` para sincronización de renta; `0 8,17,22 * * *` para habitaciones/baños).
- Job de detección de pujas cada 2 minutos; newsletter cada 5; sincronización de prospectos cada hora; publicación de propiedades diaria a las 04:00.

---

## 6. Datos a escala y rendimiento

- **Streaming** del CSV del Ministerio de Vivienda para no cargar el fichero completo en memoria.
- Comandos por lotes con `--limit` para sincronizaciones de decenas de miles de registros (`inmuebles:sync-renta --limit=10000`).
- Cache con TTL en 20+ puntos: `Cache::remember` de 6 h para la puja máxima por lote, 24 h para datos del INE, cache de publicaciones por portal y cache de prospectos.
- Subconsultas agregadas (`MAX(valor) GROUP BY id_lote_boe`) en lugar de cargar colecciones y agregar en PHP.
- `beforeQuery` para reescribir referencias de columna al cambiar el alias de tabla en una query compleja.
- `aaronfrancis/fast-paginate` para paginación eficiente en tablas grandes.

---

## 7. API y seguridad

- **Sanctum** para el endpoint de usuario y **`ApiKeyMiddleware`** propio para el catálogo de propiedades.
- **Rate limiting**: `throttle:60,1` en búsquedas por provincia/municipio/CP y `throttle:20,1` en el endpoint de fecha/hora.
- **Versionado implícito por recurso**: `/propiedad/{id}`, `/propiedad/provincia/{prov}`, `/propiedad/municipio/{muni}`, `/propiedad/codigo_postal/{cp}`, `/now`.
- Resolución de identificadores heterogéneos en un solo endpoint (`12345`, `12345-S`, `SUB-AB-1234-12345`) sin contaminar el cliente.
- **Webhook de CRM** autenticado por `application_token`, con manejo de eventos (`ONCRMCONTACTUPDATE`), creación/actualización de usuario, asignación de rol y envío de credenciales.
- **Cifrado de campos sensibles** (`PublicationQuery` con `Encrypter`) y comando `utils:recrypt-publication-queries` para **rotar la APP_KEY sin pérdida de datos**.
- 17 policies + permisos de visibilidad de panel; auditoría de requests y comandos vía event subscriber.

---

## 8. Calidad e ingeniería

- **17 clases de test** (15 feature + 2 unit) sobre SQLite in-memory: servicios de scraping, comandos con dry-run, resolución de referencias, páginas de publicación y formularios.
- **PHPStan/Larastan nivel 5** sobre `app/` y **Pint** para estilo.
- **Comandos auditables**: `--dry-run` por defecto, `--apply` explícito y acciones acotadas (`--accion=borrar|republicar`), diseñados para ejecutarse en producción.
- **Logging estructurado** con canales separados (`vip_log` dedicado) y contexto en cada error de integración.

---

## 9. Métricas del repositorio

| Métrica | Valor |
|---|---|
| Archivos PHP en `app/` | 307 |
| Líneas de PHP en `app/` | ~35.500 |
| Modelos Eloquent | 41 |
| Migraciones | 41 |
| Servicios | 14 |
| Comandos Artisan | 23 |
| Jobs | 11 |
| Policies | 17 |
| Controladores | 9 |
| Índices / únicos / FKs | 32 |
| Llamadas HTTP salientes (archivos) | 15 |
| Tests | 17 |
| Commits en `main` | 326 |

---

## 10. Bullets para el CV (backend)

- Diseñé e implementé el **pipeline de ingesta y publicación** de una plataforma de subastas: de fuentes externas (BOE, Seguridad Social) a tres portales inmobiliarios, con publicación idempotente y trazabilidad de estados por operación.
- Integré **ocho APIs y fuentes de datos públicas** (Catastro, INE, MIVAU, Bitrix24, Fotocasa Pro, Inmofactory, Idealista, Nominatim) y publiqué en **tres portales** (Fotocasa, Habitaclia e Inmofactory), encapsulando cada integración en servicios con timeouts, reintentos y logging estructurado.
- Modelé el dominio sobre un **esquema MySQL heredado** —22 modelos mapeados a tablas existentes— con dos conexiones simultáneas, sin migración de datos ni interrupción del servicio.
- Construí scrapers resilientes, incluido uno con **sesión de cookies, paginación de 34 páginas y job de 1 hora**, protegido con `ShouldBeUnique` y reintentos acotados.
- Implementé **procesamiento asíncrono** con 11 jobs (unicidad, timeouts, transacciones y hooks de fallo) y un scheduler con solapamiento controlado y alertas ante errores.
- Reduje el coste de consultas con **eager loading por defecto, cache con TTL, subconsultas agregadas y paginación eficiente**.
- Aseguré la superficie expuesta con **Sanctum + API key propia, rate limiting, RBAC con 17 policies y cifrado de campos con rotación de clave**.
- Dejé **17 tests** sobre SQLite in-memory, análisis estático nivel 5 y comandos de operación con dry-run por defecto.

---

## 11. Frases de impacto (elegí una)

- “Automaticé el ciclo completo de publicación inmobiliaria: de la detección en el BOE al anuncio en tres portales, sin intervención manual.”
- “Integré el esquema legado de la empresa sin migrar datos ni detener la operación, con dos conexiones MySQL conviviendo en el mismo dominio.”
- “Diseñé los jobs de importación con unicidad, reintentos y transacciones para que un fallo de una fuente externa no ensucie los datos.”

---

## 12. Notas de verificación

| Afirmación | Evidencia |
|---|---|
| Doble conexión MySQL | `config/database.php`; `protected $connection` en `app/Models/*` |
| Publicación multi-portal | `app/Services/PublicacionService.php`, `FotocasaproService.php`, `InmofactoryService.php` |
| Scraping BOE | `app/Services/BoeSubastaService.php`, `ApiService.php` |
| Scraping Seguridad Social | `app/Jobs/ImportTask.php` |
| Jobs únicos / reintentos / transacciones | `app/Jobs/*.php` (`ShouldBeUnique`, `tries`, `timeout`, `DB::transaction`) |
| Scheduler | `app/Console/Kernel.php`, `routes/console.php` |
| Cache | `app/Services/INERentaService.php`, `B24Service.php`, `FotocasaproService.php`, `app/Models/Propiedad.php` |
| API y throttling | `routes/api.php` |
| Cifrado y rotación de clave | `app/Console/Commands/RecryptPublicationQueries.php` |
| Calidad | `phpunit.xml`, `phpstan.neon`, `tests/` |
| Métricas | conteo de archivos y `git log` sobre `main` |

---

*Las métricas de la sección 9 son una foto del repositorio en el momento de redactar este documento. Revalidalas antes de enviar el CV.*
