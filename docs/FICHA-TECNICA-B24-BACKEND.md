# B24 — Hub de integración entre portales inmobiliarios, email y Bitrix24

> Ficha técnica para CV, **orientación backend**. Verificada contra el código del repo `b24` (rama principal, 246 commits).
> General Datum: `FICHA-TECNICA-DATUM.md` · Backend Datum: `FICHA-TECNICA-DATUM-BACKEND.md` · English: `TECHNICAL-SHEET-B24-BACKEND-EN.md`

---

## 1. Posicionamiento

Backend que **conecta ocho portales inmobiliarios con Bitrix24**: ingesta los avisos de leads por IMAP, extrae la referencia de subasta con regex, crea o actualiza el lead en el CRM y expone una API REST para que el resto del ecosistema consulte leads, prospectos, contactos, Excel y estado de subastas.

**Frase para el CV:**
> Backend engineer de un hub de integración: email → parsing → CRM, con ocho fuentes externas y una API unificada.

---

## 2. Stack

| Área | Tecnología |
|---|---|
| Framework | Laravel 11, PHP 8.2+ |
| CRM | Bitrix24 vía `andrey-tech/bitrix24-api-php`, Facade propia y cliente con `call` / `batch` |
| Email | IMAP con tres librerías (`ddeboer/imap`, `webklex/php-imap`, `directorytree/imapengine`) |
| Datos | MySQL con **tres conexiones** (`mysql`, `subastafacil_db`, `datum_db`) |
| Excel | `maatwebsite/excel`, `spatie/simple-excel`, `shuchkin/simplexlsx` |
| Logging | Handler Monolog propio que envía logs por email |
| API | REST con throttling por endpoint |

---

## 3. Qué resuelve

Los portales (Fotocasa, Habitaclia, Idealista, Milanuncios, Pisos.com, Indomio, ListGlobally, Fotocasa Pro) **no tienen una API de leads uniforme**: notifican por correo. El sistema convierte ese ruido en registros del CRM.

Flujo:

```
Portal → email de notificación → IMAP → parser por portal → referencia de subasta
      → lookup en BD BOE → creación/actualización de Lead/Prospecto → Bitrix24
```

- `LeadFinder` orquesta un servicio por portal y **normaliza el asunto/cuerpo con patrones propios**.
- Reconocimiento de referencias heterogéneas con tres regex: subasta (`SUB-XX-1234-1234X`), inmueble (`A-1234`) y lote (`A1234`).
- Deduplicación y enriquecimiento cruzando la referencia contra `inmuebles_boe` / `lotes_boe` / `subastas_boe`.

---

## 4. Arquitectura

```
app/
├── Http/Controllers/Api/   # LeadController, ProspectController, VipController,
│                           # ExcelController, SubastaController, LeadFinder
├── Services/               # 8 servicios de portal + Bitrix24 + IMAP + agencias
├── Models/                 # 26 modelos (20 sobre subastafacil_db, 2 sobre datum_db)
├── Enums/                  # LEAD_FIELDS, STATUS_ID, SOURCE_ID, CUSTOMER_TYPE,
│                           # SERVICE_TYPE, ResponseCodes, Bitrix{Email,Phone}Type
├── Facades/Bitrix24.php    # acceso estático al cliente del CRM
├── Imports/                # carga masiva desde Excel
└── Logging/                # LaravelMailHandler + CreateMailLogger
```

Decisiones que vale la pena mencionar:

- **Un servicio por portal**, todos con la misma forma (`getEmails()`), lo que permite agregarlos en un loop sin condicionales por proveedor.
- **Enums con los IDs reales de los campos del CRM** (`UF_CRM_...`), en lugar de strings mágicos dispersos.
- **Tres conexiones MySQL** conviviendo: el CRM lee de la base heredada de subastas y escribe en la base propia.
- **`batch` de Bitrix24** para agrupar llamadas y reducir round-trips.

---

## 5. Retos técnicos

1. **Parsing de emails heterogéneos**: cada portal formatea distinto; se resolvió con un servicio por proveedor y regex de referencia centralizadas.
2. **Sincronización cada minuto** (`search:leads`) con notificación por email ante fallo, sin solapamiento de ejecuciones.
3. **Mapeo de un CRM con campos personalizados**: los `UF_CRM_*` se encapsularon en enums tipados, lo que hace el código resistente a cambios de configuración del CRM.
4. **Lectura de archivos en Drive/Docs del CRM** por nombre y carpeta, con descarga y cache local.
5. **Logging accionable**: handler de Monolog que envía los logs críticos por email, evitando depender de revisar el servidor.

---

## 6. Métricas

| Métrica | Valor |
|---|---|
| Archivos PHP | 71 |
| Líneas de PHP | 9.197 |
| Modelos | 26 |
| Servicios | 14 (8 de portal + 6 de plataforma) |
| Endpoints REST | 35 |
| Conexiones MySQL | 3 |
| Commits | 246 |

---

## 7. Bullets para el CV

- Construí un **hub de integración** entre ocho portales inmobiliarios y Bitrix24, convirtiendo emails de notificación en leads del CRM con deduplicación y enriquecimiento contra la base de subastas.
- Implementé un **parser por proveedor** con interfaz común y regex de referencia que toleran tres formatos distintos de identificador.
- Encapsulé **más de una decena de campos personalizados del CRM** en enums tipados, eliminando strings mágicos del dominio.
- Diseñé una **API REST de 35 endpoints** (leads, prospectos, contactos, Excel, Drive, subastas) con throttling por endpoint.
- Operé el sistema con un **scheduler cada minuto** y alertas por email ante fallo, más un handler de Monolog que notifica logs críticos.

---

## 8. Frase de impacto

> “Convertí el ruido de ocho portales inmobiliarios —que solo notifican por email— en leads estructurados y deduplicados dentro del CRM.”

---

## 10. Verificación

| Afirmación | Evidencia |
|---|---|
| 8 servicios de portal | `app/Services/{fotocasaPro,fotocasa,habitaclia,idealista,milanuncios,pisos,listGlobally,Indomio}Service.php` |
| Bitrix24 + batch | `app/Services/B24ApiService.php`, `app/Facades/Bitrix24.php`, `app/Services/Bitrix24API.php` |
| Ingesta IMAP | `app/Services/ImapService.php`, `app/Services/ImapEngineService.php`, `app/Http/Controllers/Api/LeadFinder.php` |
| Regex de referencias | `app/Http/Controllers/Api/LeadFinder.php` (`$subasta_pattern`, `$inmueble_pattern`, `$lote_pattern`) |
| Scheduler cada minuto | `routes/console.php` |
| Handler de logs por email | `app/Logging/LaravelMailHandler.php` |
| Tres conexiones | `rg "connection = '" app/Models` |
| 35 endpoints | `php artisan route:list --path=api` |
