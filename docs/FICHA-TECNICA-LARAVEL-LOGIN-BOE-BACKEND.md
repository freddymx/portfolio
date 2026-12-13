# laravel-login-boe — Automatización de login y sesiones con IA + navegador real

> Ficha técnica para CV, **orientación backend**. Verificada contra el repo `laravel-login-boe` (147 commits).
> Ver también: `FICHA-TECNICA-DATUM-BACKEND.md` · `FICHA-TECNICA-B24-BACKEND.md` · English: `TECHNICAL-SHEET-LARAVEL-LOGIN-BOE-BACKEND-EN.md`

---

## 1. Posicionamiento

Servicio de automatización que **mantiene sesiones autenticadas** en el Portal de Subastas del BOE y en la Seguridad Social, resolviendo captchas con un modelo de visión (DeepSeek) y, cuando falla, derivando a un **formulario humano temporal enviado por email**. Recupera los códigos de verificación por IMAP y gestiona el ciclo de vida de las sesiones.

**Frase para el CV:**
> Backend de automatización con IA en el loop: captchas resueltos por modelo, fallback humano por email y sesiones reales de navegador.

---

## 2. Stack

| Área | Tecnología |
|---|---|
| Framework | **Laravel 12.70** (el README dice 11: está desactualizado), PHP 8.2+ |
| Navegador | `chrome-php/chrome` (Chrome headless con CDP) + `spatie/browsershot` |
| IA | `deepseek-php/deepseek-laravel` (modelos de visión/texto) |
| Email | `webklex/laravel-imap` v6 para 2FA y códigos de verificación |
| Imagen | `spatie/image` para recorte y preprocesado de captchas |
| DOM | `symfony/dom-crawler` para extraer datos del HTML del portal |
| Seguridad de datos | Cifrado de credenciales (`Encrypter`) y expiración de contraseñas |

---

## 3. Qué resuelve

Los portales del BOE y de la Seguridad Social **no ofrecen API**: hay que navegar, autenticarse y resolver captchas. Sin sesión válida, no hay datos de subastas ni de pujas.

El sistema sostiene ese acceso de forma desatendida:

```
login → captcha → [IA resuelve] ─sí→ sesión válida
                        └─no→ formulario temporal (token 40 chars) → email al operador
                                    → captcha resuelto a mano → POST → sesión
     → 2FA por email (IMAP) → sesión persistida → renovación automática
```

- **Captcha con IA**: `CaptchaService` (920 líneas) recorta la imagen, la envía al modelo y valida la respuesta.
- **Fallback human-in-the-loop**: `TemporaryFormService` genera un token de 40 caracteres, sirve un formulario público acotado (`/form/{token}`) y el operador completa el captcha; limpieza diaria por scheduler.
- **2FA por correo**: `CodeMailService` lee la bandeja, extrae el código y lo inyecta en el flujo; un listener registra cada email enviado.
- **Ciclo de vida de la sesión**: alta, actualización, baja y renovación, con credenciales cifradas y comando de expiración de contraseñas.

---

## 4. Arquitectura

```
app/
├── Http/Controllers/   # LoginController (784), EmailController (266),
│                       # CaptchaController (155), ResponseController (106),
│                       # ImageController (93), TemporaryFormController (60)
├── Services/           # CaptchaService (920), CodeMailService (301),
│                       # SessionService (196), DeepSeekService (122),
│                       # BrowserLauncher (76), TemporaryFormService (44)
├── Models/             # Sesiones (342), TemporaryForm, User
├── Console/Commands/   # passwordExpiration, EncryptString, CleanupTemporaryForms
├── Listeners/          # LogSentEmails
└── Enums/              # BoeResponseStatus
```

Decisiones técnicas:

- **Separación por responsabilidad**: navegador (`BrowserLauncher`), IA (`DeepSeekService`), captcha (`CaptchaService`), correo (`CodeMailService`) y sesión (`SessionService`). El controlador orquesta, no implementa.
- **IA opcional y degradable**: si el modelo no responde o la confianza es baja, el flujo no se rompe: pasa a intervención humana.
- **Formulario temporal con token y caducidad**, en lugar de pedir credenciales por email.
- **Cifrado de credenciales de terceros** y comando de rotación (`EncryptString`).

---

## 5. Retos técnicos

1. **Captchas en un tercero que no controlás**: se resolvió combinando IA con un fallback humano, priorizando no bloquear el pipeline.
2. **Sesiones de navegador reales**: Chrome headless con CDP, manejo de cookies y persistencia entre ejecuciones.
3. **2FA sin intervención**: lectura de correo por IMAP, parsing del código y enganche en el flujo de login.
4. **Datos sensibles**: credenciales de portales cifradas en reposo, con comando de expiración y rotación.
5. **Higiene operativa**: limpieza programada de formularios temporales para no dejar superficie abierta.

---

## 6. Métricas

| Métrica | Valor |
|---|---|
| Archivos PHP | 30 |
| Líneas de PHP | 4.085 |
| Servicios | 6 |
| Controladores | 8 |
| Comandos | 3 |
| Clases de test | 6 (mayormente unitarias) |
| Commits | 147 |

---

## 7. Bullets para el CV

- Construí un servicio que **mantiene sesiones autenticadas** en portales sin API (BOE y Seguridad Social) usando Chrome headless con CDP.
- Implementé resolución de captchas con **modelo de visión (DeepSeek)** y un **fallback humano** por formulario temporal con token y caducidad.
- Automaticé la **obtención de códigos 2FA por IMAP**, integrándolos en el flujo de login sin intervención manual.
- Diseñé el **ciclo de vida de las sesiones** (alta, renovación, baja) con credenciales cifradas y expiración programada.
- Escribí **tests unitarios** sobre detección de estado del captcha, recorte de imagen, sesión y formularios temporales.

---

## 8. Frase de impacto

> “Automaticé el acceso a portales sin API resolviendo captchas con IA, y cuando el modelo falla, el sistema pide ayuda a un humano sin romper el pipeline.”

---

## 10. Verificación

| Afirmación | Evidencia |
|---|---|
| Laravel 12.70 | `php artisan --version`; `composer.json` (`^12.60`) |
| Chrome headless | `app/Services/BrowserLauncher.php`; deps `chrome-php/chrome`, `spatie/browsershot` |
| Captcha con IA | `app/Services/CaptchaService.php`, `app/Services/DeepSeekService.php` |
| Fallback humano | `app/Services/TemporaryFormService.php`, `routes/web.php` (`/form/{token}`) |
| 2FA por IMAP | `app/Services/CodeMailService.php`; dep `webklex/laravel-imap` |
| Ciclo de sesión | `app/Services/SessionService.php`, `app/Models/Sesiones.php` |
| Cifrado y rotación | `app/Console/Commands/EncryptString.php`, `app/Http/Controllers/EncryptController.php` |
| Tests | `tests/Unit/*`, `tests/Feature/ImapAccessFailureWarningTest.php` |
