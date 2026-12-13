# laravel-login-boe — Login and session automation with AI and a real browser

> CV-oriented technical sheet, **backend focus**. Verified against the `laravel-login-boe` repository (147 commits).
> See also: `FICHA-TECNICA-DATUM-BACKEND.md` · `FICHA-TECNICA-B24-BACKEND.md` · Spanish version: `FICHA-TECNICA-LARAVEL-LOGIN-BOE-BACKEND.md`

---

## 1. Positioning

An automation service that **keeps authenticated sessions** on the Spanish Official Gazette auction portal (BOE) and on the Social Security portal, solving captchas with a vision model (DeepSeek) and, when that fails, handing over to a **temporary human-facing form delivered by email**. It retrieves verification codes over IMAP and manages the full session lifecycle.

**CV headline:**
> Automation backend with AI in the loop: model-solved captchas, email-based human fallback and real browser sessions.

---

## 2. Stack

| Area | Technology |
|---|---|
| Framework | **Laravel 12.70** (the README says 11 — outdated), PHP 8.2+ |
| Browser | `chrome-php/chrome` (headless Chrome over CDP) + `spatie/browsershot` |
| AI | `deepseek-php/deepseek-laravel` (vision/text models) |
| Email | `webklex/laravel-imap` v6 for 2FA and verification codes |
| Images | `spatie/image` for captcha cropping and preprocessing |
| DOM | `symfony/dom-crawler` for extracting data from the portal HTML |
| Data security | Credential encryption (`Encrypter`) and password expiry |

---

## 3. What it solves

The BOE and Social Security portals **offer no API**: you must navigate, authenticate and solve captchas. Without a valid session there is no auction or bid data.

The system sustains that access unattended:

```
login → captcha → [AI solves] ─yes→ valid session
                        └─no→ temporary form (40-char token) → emailed to the operator
                                  → captcha solved by hand → POST → session
     → email 2FA (IMAP) → persisted session → automatic renewal
```

- **AI captcha**: `CaptchaService` (920 lines) crops the image, sends it to the model and validates the answer.
- **Human-in-the-loop fallback**: `TemporaryFormService` issues a 40-character token, serves a scoped public form (`/form/{token}`) and the operator completes the captcha; a daily scheduler cleans expired forms.
- **Email 2FA**: `CodeMailService` reads the mailbox, extracts the code and injects it into the flow; a listener records every sent email.
- **Session lifecycle**: create, update, revoke and renew, with encrypted credentials and a password-expiry command.

---

## 4. Architecture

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

Technical decisions:

- **Responsibility split**: browser (`BrowserLauncher`), AI (`DeepSeekService`), captcha (`CaptchaService`), email (`CodeMailService`) and session (`SessionService`). The controller orchestrates; it does not implement.
- **AI is optional and degradable**: if the model fails or confidence is low, the flow does not break — it hands over to a human.
- **Tokenised, expiring temporary form** instead of asking for credentials by email.
- **Third-party credential encryption** plus a rotation command (`EncryptString`).

---

## 5. Technical challenges

1. **Captchas on a third party you don't control**: solved by combining AI with a human fallback, prioritising pipeline availability.
2. **Real browser sessions**: headless Chrome over CDP, cookie handling and persistence across runs.
3. **Unattended 2FA**: IMAP mailbox reading, code parsing and hooking into the login flow.
4. **Sensitive data**: portal credentials encrypted at rest, with expiry and rotation commands.
5. **Operational hygiene**: scheduled cleanup of temporary forms so no surface is left open.

---

## 6. Metrics

| Metric | Value |
|---|---|
| PHP files | 30 |
| PHP lines | 4,085 |
| Services | 6 |
| Controllers | 8 |
| Commands | 3 |
| Test classes | 6 (mostly unit) |
| Commits | 147 |

---

## 7. CV bullets

- Built a service that **keeps authenticated sessions** on portals without an API (BOE and Social Security) using headless Chrome over CDP.
- Implemented captcha solving with a **vision model (DeepSeek)** plus a **human fallback** through a tokenised, expiring temporary form.
- Automated **2FA code retrieval over IMAP**, wiring it into the login flow with no manual step.
- Designed the **session lifecycle** (create, renew, revoke) with encrypted credentials and scheduled expiry.
- Wrote **unit tests** covering captcha state detection, image cropping, session handling and temporary forms.

---

## 8. Impact statement

> “I automated access to portals with no API by solving captchas with AI — and when the model fails, the system asks a human for help without breaking the pipeline.”

---

## 9. Verification

| Claim | Evidence |
|---|---|
| Laravel 12.70 | `php artisan --version`; `composer.json` (`^12.60`) |
| Headless Chrome | `app/Services/BrowserLauncher.php`; deps `chrome-php/chrome`, `spatie/browsershot` |
| AI captcha | `app/Services/CaptchaService.php`, `app/Services/DeepSeekService.php` |
| Human fallback | `app/Services/TemporaryFormService.php`, `routes/web.php` (`/form/{token}`) |
| IMAP 2FA | `app/Services/CodeMailService.php`; dep `webklex/laravel-imap` |
| Session lifecycle | `app/Services/SessionService.php`, `app/Models/Sesiones.php` |
| Encryption and rotation | `app/Console/Commands/EncryptString.php`, `app/Http/Controllers/EncryptController.php` |
| Tests | `tests/Unit/*`, `tests/Feature/ImapAccessFailureWarningTest.php` |

*Note: `Sesiones` builds SQL through string concatenation and `/read`, `/sms`, `/admin/generate-url` are not behind the API key middleware. Do not present data-layer security as hardened, and do not quote a captcha accuracy rate — none is recorded.*
