# Datum — Sistema de Gestión de Subastas Judiciales

> **Ficha técnica del proyecto para incorporar a un CV.**
> Documento basado en el código del repositorio (`main`), no en estimaciones. Las cifras se obtuvieron por conteo directo de archivos y la lista de integraciones por inspección de servicios, comandos y configuración.

---

## 1. Resumen en una línea

Plataforma Laravel 11 + Filament 3 que **ingesta, enriquece, valora y publica automáticamente subastas judiciales españolas** (BOE) en portales inmobiliarios, con paneles separados por rol/departamento y un back-office de operaciones (pujas, órdenes, prospectos, newsletter).

**Para el CV (versión corta):**
> Desarrollo full-stack de una plataforma de gestión de subastas judiciales: scraping del BOE, enriquecimiento catastral y socioeconómico, valoración de mercado y publicación automática multi-portal (Fotocasa, Habitaclia, Inmofactory), sobre Laravel 11, Filament 3 y MySQL con un esquema legado multi-conexión.

---

## 2. Contexto y problema de negocio

- Las subastas judiciales se publican en `subastas.boe.es` en un formato pensado para consulta manual, no para operación.
- El negocio necesita: **detectar oportunidades** (valor de mercado vs. tasación vs. puja), **decidir** (legal/ventas), **pujar** (con depósitos, tramos y tiempos límite) y **comercializar** el inmueble en portales.
- El sistema centraliza ese flujo para tres departamentos — **Ventas, Legal, IT** — más un **panel de cliente VIP** para inversores.

---

## 3. Stack tecnológico

| Capa | Tecnología |
|---|---|
| Lenguaje | PHP 8.2+ (`declare(strict_types=1)` en código nuevo) |
| Framework | Laravel 11.57 (estructura de directorios tipo Laravel 10: kernels y providers explícitos) |
| Admin / UI | Filament 3, Livewire 3, Alpine.js |
| Estilos | Tailwind CSS 3, daisyUI 4, Flowbite 2, Vite 4 |
| Base de datos | MySQL 8 con **dos conexiones** (`mysql` y `subastafacil_db`) + SQLite in-memory para tests |
| Autenticación / RBAC | Laravel Sanctum (API), `spatie/laravel-permission` (roles y permisos) |
| Multimedia | `spatie/laravel-medialibrary` + plugin Filament |
| Documentos / Excel | `pxlrbt/filament-excel`, exports e imports de Filament |
| PDF / capturas | `spatie/browsershot` |
| Observabilidad | `opcodesio/log-viewer`, `laravel-debugbar`, logging por canal (`vip_log`) |
| Calidad | PHPUnit 10, PHPStan + Larastan (nivel 5), Laravel Pint |

Paquetes propios del dominio que vale la pena mencionar: `calebporzio/sushi` (dataset estático del portal), `korridor/laravel-has-many-merged`, `saade/filament-fullcalendar`, `dotswan/filament-map-picker`.

---

## 4. Arquitectura

### 4.1 Paneles Filament (4)

| Panel | Ruta | Rol |
|---|---|---|
| `admin` | `/admin` | Panel principal (default). 21 resources, 7 widgets, calendario y páginas operativas |
| `vip` | `/vip` | Portal del inversor. **SPA**, top navigation, ancho completo, paleta corporativa propia, sin dark mode ni búsqueda global |
| `inmodata` | `/inmodata` | Panel de valoraciones de subasta |
| `app` | `/app` | Panel secundario (ámbar) |

Recursos principales del admin: subastas, lotes (inmuebles/vehículos/muebles), pujas, órdenes de puja, propiedades, agencias, inmobiliarias, representados, autoridades, usuarios, roles, permisos, sesiones, alertas, newsletter (campañas y plantillas), filtros e intereses.
Recursos del panel VIP: propiedades, filtros guardados, intereses.

### 4.2 Capas

```
app/
├── Filament/        # 21 resources admin + 3 VIP + 1 Inmodata, 5 páginas, 8 widgets
├── Models/          # 41 modelos (nombres de dominio en español)
├── Services/        # 14 servicios: integración y lógica de publicación
├── Jobs/            # 11 jobs de cola
├── Console/Commands # 23 comandos Artisan (la mayoría con --dry-run)
├── Policies/        # 17 policies
├── Support/         # Value Objects (ReferenceCode, ReferenciaSubasta)
├── Helpers/         # RCHelper (Catastro), DataHelper, TemplateDesc, UrlHelper, FileHelper
├── Enums/           # ServiceType, AlertTypeEnum, InmofactoryResponseCode
├── Listeners/       # ActivityLogEventSubscriber, SubastaStateCheckedListener
└── Tables/Forms/    # columnas y componentes Filament reutilizables
```

**Patrón dominante:** controladores mínimos (9) → servicios de aplicación → modelos Eloquent. La lógica pesada vive en `app/Services` (`PublicacionService` supera las 1.200 líneas y es el núcleo del negocio).

### 4.3 Esquema legado multi-conexión

Uno de los rasgos técnicos más particulares: la app **convive con una base de datos heredada** ya poblada por el sistema anterior.

- Conexión `subastafacil_db`: tablas `inmuebles_boe`, `lotes_boe`, `subastas_boe`, `pujas_boe`, `ordenes_puja`, `provincias`, `municipios`, etc. Sin `created_at`/`updated_at` (`$timestamps = false`), claves primarias propias (`id_inmueble_boe`, `id_lote_boe`) y nomenclatura en español.
- Conexión `mysql`: tablas nuevas del producto (publicaciones, usuarios, intereses, newsletter, alertas).
- Relaciones no triviales resueltas con `hasOneThrough` (Propiedad → Lotes_boe → Subastas_boe) y con `protected $with` para evitar N+1.

---

## 5. Módulos funcionales

### 5.1 Ingesta y seguimiento de subastas (BOE)

- Ingesta vía API interna (`boe.subastafacil.com`) con cliente Guzzle dedicado, timeout de 30 s, reintento controlado y mapeo de errores HTTP a arrays de error.
- Scraper HTTP propio (`BoeSubastaService`) que resuelve la **fecha de conclusión** de una subasta: POST de formulario a `subastas_ava.php`, extracción del `idBus` por regex, GET a `detalleSubasta.php` y parseo del HTML con `html_entity_decode` + regex tolerante a variaciones de markup.
- Estados de subasta normalizados (`celebrandose`, `finalizada`, `concluida`, `cancelada`, `proximamente`) y job periódico de comprobación de estado con notificación por email en caso de fallo.

### 5.2 Publicación automática en portales inmobiliarios

Núcleo del producto. `PublicacionService` orquesta el ciclo de vida completo:

1. **Detección de estado**: consulta al portal si el inmueble ya está publicado (cacheado) antes de decidir crear o actualizar → publicación **idempotente**.
2. **Creación**: POST con payload JSON y `PublicationId` por portal (**Fotocasa** y **Habitaclia** vía Fotocasa Pro; **Inmofactory** con su propia API Bearer).
3. **Actualización**: PUT por `external_id`.
4. **Retirada**: DELETE y marcado como despublicado.
5. **Trazabilidad**: cada operación persiste estado (`publicado` / `error`), respuesta de la API, mensaje de error y timestamps en `publicaciones`.

Detalles de ingeniería relevantes:

- **Descripciones generadas** con vistas Blade (`fotocasa-desc`, `fotocasa-desc-fondo`, `fotocasa-desc-fondo-cdr`) según el tipo de bien y si es fondo/CDR.
- **Códigos de publicación** con formato `{id_inmueble_boe}-{sufijo_agencia}` encapsulados en el Value Object `ReferenceCode` (`create`, `parse`, `isValid`, normalización de sufijo).
- **Depuración de datos**: comandos `publicaciones:depurar-referencias` y `publicaciones:restaurar-externas` para detectar publicaciones cuyo código no cumple el formato, con `--apply --accion=borrar|republicar` y validación previa en dry-run.
- **Importación de referencias catastrales desde Excel** de la agencia, emparejando por `id_subasta` + `lote` (`inmuebles:completar-referencias`).
- Publicación y despublicación también expuestas como páginas operativas en el panel (`PropertyPublicationPage`, `PropertyUnPublicationPage`).

### 5.3 Enriquecimiento de datos

| Fuente | Uso | Implementación |
|---|---|---|
| **Catastro** | Coordenadas, referencia, localización, dirección y datos constructivos | `RCHelper` sobre la API oficial con `DOMDocument` + `DOMXPath` |
| **Superficie** | Superficie útil/construida desde RC o desde texto libre | `SurfaceRCService`, `SurfaceTextService` |
| **Descripciones** | Extracción de habitaciones, baños y características desde texto en lenguaje natural | `PropertyCharacteristicsExtractorService`: normaliza números escritos en letras y aplica patrones |
| **Valoración de mercado** | Valor actual vs. tasación vs. valor de subasta | Comando `add-valoracion-properties` + `idealistaController` / `idealistaValueCommand` |
| **Renta per cápita** | Contexto socioeconómico por municipio | `INERentaService`: API Tempus del INE (indicador 284048), tablas por provincia, cache 24 h y dataset municipal de `codeforspain` |
| **Precio de alquiler** | Referencia de mercado | `MinisterioViviendaService`: CSV de MIVAU (`cdn.mivau.gob.es`) importado **en streaming** por año |
| **Geocoding / mapas** | Normalización de direcciones y mapas estáticos | Nominatim (OpenStreetMap) y Yandex Static Maps |

### 5.4 Operación de pujas

- `Orden_puja` modela la orden completa: depósito constituido, puja mínima y máxima, tramo, tiempos de puja normal y límite, reserva de postura, estado y resultado (`ganamos`).
- Job `DetectarNuevasPujasJob` cada 2 minutos para órdenes activas; `GetLastBids` consolida las pujas de subastas finalizadas.
- Estadísticas agregadas de subastas (`EstadisticasSubastas`, 672 líneas) y comando de prospectos con capacidad adquisitiva.

### 5.5 CRM y captación (Bitrix24)

- `B24Service`: prospectos por fecha, leads por identificador de subasta, actualización de leads, contactos por email y tracking de leads de Excel.
- Webhook `POST /register/vip` autenticado por `application_token`, que procesa el evento `ONCRMCONTACTUPDATE`: crea o actualiza el usuario VIP, asigna rol, genera contraseña aleatoria y envía credenciales por email (copia oculta al admin).
- Sincronización horaria de prospectos (`SyncProspectosFromApiJob`).

### 5.6 Portal VIP y comunicaciones

- Filtros guardados, lista de intereses por inmueble y alertas segmentadas por rol.
- `AlertMiddleware` inyecta notificaciones persistentes de Filament en cada request, con control de leídas en sesión y enlaces "más información".
- Newsletter completo: plantillas, campañas programadas (`newsletter:process-scheduled` cada 5 minutos), envío por lotes en cola y job de cierre de campaña.
- Mailable de avisos y de alta de usuario con credenciales.

---

## 6. Retos técnicos resueltos (lo que se lleva al CV)

1. **Integración con un esquema heredado sin romper el negocio.** Dos conexiones MySQL simultáneas, tablas sin timestamps y PKs no convencionales, modeladas con Eloquent sin migrar los datos.
2. **Publicación idempotente multi-portal.** Detección previa de publicación, `external_id`, cache y estados persistidos para evitar duplicados y publicaciones huérfanas.
3. **Scraping resiliente.** Parseo de HTML del BOE con regex tolerante, decodificación de entidades y degradación controlada (`null` en lugar de excepción) con logging estructurado.
4. **Normalización de datos sucios.** Extracción de habitaciones/baños desde descripciones en lenguaje natural (números en letras incluidas) y resolución de superficie desde tres fuentes distintas.
5. **Importaciones grandes sin agotar memoria.** Lectura en streaming del CSV del Ministerio de Vivienda y comandos por lotes (`--limit`) para sincronizaciones de decenas de miles de registros.
6. **Rotación de claves con datos cifrados.** `utils:recrypt-publication-queries` re-encripta `PublicationQuery` con la `APP_KEY` anterior, sin pérdida de datos.
7. **Auditoría de datos operativos.** Comandos de diagnóstico con dry-run por defecto y `--apply` explícito, pensados para ejecutarse en producción sin riesgo.
8. **Rendimiento de consultas.** Subconsultas agregadas para la puja máxima por lote, cache de 6 h, `beforeQuery` para reescribir referencias de columnas y eager loading por defecto en los modelos.

---

## 7. Seguridad y cumplimiento

- **RBAC de dos niveles**: roles de `spatie/laravel-permission` (Ventas, Legal, IT, Vip) + **17 policies** por modelo.
- **Visibilidad condicional del panel**: el enlace a administración en el panel VIP depende del permiso `view_panel_admin`.
- **API**: Sanctum para usuario autenticado, `ApiKeyMiddleware` propio para el endpoint de propiedades y **rate limiting** (`throttle:60,1` en búsquedas, `throttle:20,1` en `/now`).
- **Cifrado de datos sensibles** (`PublicationQuery` con `Encrypter`) y procedimiento documentado de re-encriptación.
- **Webhooks verificados** por token de aplicación.
- **Trazabilidad**: `ActivityLogEventSubscriber`, canales de log dedicados y log viewer integrado.
- **Cumplimiento GDPR** en el tratamiento de datos de contacto y publicaciones (ver README del proyecto).

---

## 8. Calidad y operación

- **17 clases de test** (15 feature + 2 unit) sobre SQLite in-memory, incluyendo tests de los servicios de scraping, de los comandos con dry-run, de resolución de referencias y de las páginas de publicación.
- **PHPStan/Larastan nivel 5** sobre `app/` y **Pint** para estilo.
- **Scheduler** con `withoutOverlapping`, salida a logs por tarea, notificación por email en éxito/fallo y cron expressions personalizadas.
- **11 jobs en cola** y **23 comandos Artisan** de operación.

---

## 9. Métricas del repositorio

| Métrica | Valor |
|---|---|
| Archivos PHP en `app/` | 307 |
| Líneas de PHP en `app/` | ~35.500 |
| Modelos Eloquent | 41 |
| Migraciones | 41 |
| Recursos Filament | 21 (admin) + 3 (VIP) + 1 (Inmodata) |
| Widgets | 7 (admin) + 1 (VIP) |
| Servicios de aplicación | 14 |
| Comandos Artisan | 23 |
| Jobs | 11 |
| Policies | 17 |
| Controladores | 9 |
| Mailables | 4 |
| Vistas Blade | 38 |
| Paneles Filament | 4 |
| Tests | 17 |
| Commits en `main` | 326 |

---

## 10. Competencias que demuestra (bullets listos para el CV)

**Backend**
- Diseño y evolución de monolito modular en Laravel 11 con capa de servicios, jobs y scheduler.
- Modelado Eloquent sobre esquema legado multi-base de datos (dos conexiones MySQL, PKs y nomenclatura no convencionales).
- Integración de APIs de terceros: BOE, Fotocasa Pro (Fotocasa y Habitaclia), Inmofactory, Bitrix24, Catastro, INE, MIVAU.
- Scraping HTTP y parsing de HTML con regex y DOM, con manejo de errores y logging estructurado.
- Procesamiento de datos a escala: importaciones en streaming, comandos por lotes, caches y subconsultas agregadas.
- Seguridad: RBAC con policies, API keys, rate limiting, cifrado de campos y rotación de claves.

**Frontend / producto**
- Construcción de 4 paneles administrativos con Filament 3, Livewire y Alpine (SPA, theming por panel, navegación condicional por permisos).
- Formularios complejos, tablas filtrables, exporters a Excel, widgets y páginas operativas a medida.

**Ingeniería**
- Automatización end-to-end de un flujo de negocio completo: detección → enriquecimiento → valoración → publicación → seguimiento.
- Testing con PHPUnit sobre SQLite in-memory, análisis estático con Larastan y formateo con Pint.
- Diseño de comandos idempotentes y auditables (dry-run por defecto, `--apply` explícito).

**Frases de impacto (elegí una)**
- “Automaticé la publicación de inmuebles judiciales en tres portales, eliminando la carga manual y los duplicados.”
- “Construí la capa de enriquecimiento que cruza Catastro, INE y MIVAU para valorar cada inmueble antes de pujar.”
- “Diseñé la integración con un esquema legado de 22 modelos mapeados a tablas existentes, sin migrar datos ni detener la operación.”

---

## 11. Glosario para el reclutador

- **BOE / subastas.boe.es**: Boletín Oficial del Estado; publica las subastas judiciales y notariales de España.
- **Catastro**: registro oficial de inmuebles; su API devuelve referencia, superficie, año y coordenadas.
- **Ref. catastral**: identificador único de un inmueble.
- **Tasación / valor de subasta / valor de mercado**: los tres precios que el sistema compara para detectar oportunidades.
- **Orden de puja**: instrucción interna con mínimos, máximos y tramos para pujar por un lote.
- **Inmofactory**: proveedor de datos y sincronización inmobiliaria.
- **Bitrix24**: CRM donde viven los prospectos y contactos comerciales.

---

## 12. Notas de verificación

| Afirmación | Evidencia en el repo |
|---|---|
| 4 paneles Filament | `app/Providers/Filament/{Admin,App,Vip,Inmodata}PanelProvider.php` |
| Doble conexión MySQL | `config/database.php` (`mysql`, `subastafacil_db`) y `protected $connection` en `app/Models/*` |
| Publicación multi-portal | `app/Services/PublicacionService.php`, `FotocasaproService.php`, `InmofactoryService.php` |
| Scraping BOE | `app/Services/BoeSubastaService.php`, `ApiService.php` |
| Catastro | `app/Helpers/RCHelper.php` |
| INE / MIVAU | `app/Services/INERentaService.php`, `MinisterioViviendaService.php` |
| Bitrix24 | `app/Services/B24Service.php`, `routes/api.php` (`/register/vip`) |
| Cifrado y rotación | `app/Console/Commands/RecryptPublicationQueries.php`, `app/Models/PublicationQuery.php` |
| Scheduler | `app/Console/Kernel.php`, `routes/console.php` |
| Métricas | conteo de archivos y `git log` sobre `main` |

---

*Documento generado a partir del código en la rama `main`. Si el repositorio cambia, las métricas de la sección 9 quedan desactualizadas: conviene revalidarlas antes de enviar el CV.*
