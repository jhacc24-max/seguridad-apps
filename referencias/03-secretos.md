# 03 · Secretos y claves

Caso real que motiva esto: en un repo del usuario se subió un archivo con credenciales reales de Firebase (cuenta de servicio). Borrarlo no basta: queda en el historial de Git y en copias. Se rota la clave.

## Qué es secreto y qué no
| Público (puede ir al frontend) | Secreto (solo servidor, Edge Function o secreto de CI) |
|---|---|
| URL de Supabase, clave `sb_publishable_` (o `anon` legacy) | `sb_secret_`, `service_role`, contraseña de Postgres, JWT secret |
| Config web de Firebase (`AIza...`) restringida por dominio | `serviceAccountKey.json`, claves privadas `-----BEGIN PRIVATE KEY-----` |
| Clave del sitio de Turnstile | Clave secreta de Turnstile |
| Id de número de WhatsApp | Token de acceso de WhatsApp/Meta, App Secret, verify token |
| — | Claves de IA (OpenAI, Anthropic, Gemini), Yape/pasarelas, SMTP/SendGrid, tokens de GitHub, Cloudflare API |

Variables `VITE_*`, `NEXT_PUBLIC_*`, `EXPO_PUBLIC_*` terminan en el navegador: nunca poner ahí un secreto.

## Escaneo
- Principal: **Betterleaks** (MIT, de los autores de Gitleaks; Gitleaks quedó "completo" y solo recibe parches). Repo actual: `betterleaks dir . --redact`; historial: `betterleaks git . --redact`. (Si en la versión instalada cambian los subcomandos, mira `betterleaks --help`.)
- Barrido profundo ocasional: **TruffleHog** (AGPL-3.0) con `--no-verification` por defecto; la verificación en vivo (que prueba la clave contra el proveedor) solo con su sí, porque envía la clave hacia afuera.
- Antes de cada commit: `plantillas/pre-commit-secretos.sh` (instalar en `.git/hooks/pre-commit`).
- En GitHub: activar Secret scanning y Push protection (Settings > Code security), gratis en repos públicos; en privados depende del plan: revisarlo, y si no está, el workflow `plantillas/seguridad.yml` cubre el escaneo.
- También buscar en: el `dist/` o build publicado (claves que el bundler incrustó), capturas y PDFs del repo, `docs-base/`, issues y descripciones de PR.

## Dónde guardarlos
- Local: `.env` (fuera de Git) + `.env.example` con nombres y valores falsos.
- Supabase Edge Functions: `supabase secrets set NOMBRE=...`.
- Cloudflare Pages/Workers: Variables y secretos cifrados del proyecto (o `wrangler secret put`).
- GitHub Actions: Secrets del repo o de un Environment con aprobación; nunca imprimirlos; preferir OIDC cuando el proveedor lo acepte.
- Un secreto por app y por entorno (pruebas ≠ producción), con el mínimo permiso posible.

## Rotación
- Rotar al menos una vez al año, cuando alguien deja el proyecto y siempre que haya duda.
- Idea tomada de GitGuardian (versión libre): mantener en `.seguridad/inventario-secretos.md` una tabla SIN valores: nombre, servicio, dónde se usa, quién lo puede rotar, enlace al panel, fecha de última rotación. Así un incidente se resuelve en minutos.
- Trampas (opcional): un "canarytoken" gratuito (Thinkst Canarytokens) en un archivo señuelo avisa por correo si alguien lo usa.
