# 07 · Despliegue: GitHub, GitHub Actions, Cloudflare, dominio

## GitHub (cuenta y repos)
- MFA en la cuenta (llave de seguridad o app), revisar sesiones y tokens viejos (Settings > Developer settings), tokens con vencimiento y permisos finos.
- Repos de clientes y apps con datos: privados. Rama `main` protegida (sin push directo, PR obligatorio si hay más de una persona).
- Activar Dependabot alerts, Secret scanning y Push protection donde el plan lo permita.

## GitHub Actions (revisar con **zizmor**, MIT, v1.33, y actionlint)
- `permissions:` mínimos a nivel de workflow (`contents: read`) y subir solo por job lo necesario.
- Fijar cada `uses:` a un SHA completo con comentario de versión (`actions/checkout@<sha> # v7.0.1`). Los tags se pueden reapuntar (pasó con trivy-action).
- Evitar `pull_request_target` y `workflow_run` con código del PR; nunca `${{ github.event.* }}` directo dentro de `run:` (inyección): pasarlo por `env:`.
- `persist-credentials: false` en checkout si no se hace push.
- Secretos en Environments con aprobación para producción; nunca en logs (`echo` de secretos).
- OpenSSF Scorecard (Apache-2.0) da una nota del repo; útil una vez por trimestre.
- `zizmor .github/workflows` en el modo Completo; `zizmor --fix` arregla parte automáticamente.

## Cloudflare (Pages/Workers)
- Cabeceras con `_headers` (plantilla) y redirección a HTTPS + HSTS.
- Plan gratis: SSL "Full (strict)", Bot Fight Mode, WAF gestionado gratuito, una regla de rate limiting para login/API, Turnstile en formularios.
- Variables secretas como "Encrypted"; vistas previas de ramas (`*.pages.dev`) pueden quedar públicas: protegerlas con Cloudflare Access (gratis hasta cierto número de usuarios) si muestran datos.
- Token de la API de Cloudflare con permisos limitados a la zona/proyecto.

## Dominio y correo
- Bloqueo de transferencia y MFA en el registrador.
- SPF, DKIM y DMARC (`p=quarantine` al menos) para que no suplanten su correo.
- DNSSEC si el registrador lo ofrece gratis.

## Antes de publicar (lista final)
- [ ] `revisar.sh` sin 🔴 ni 🟠 abiertos
- [ ] Advisors de Supabase sin ERROR
- [ ] Cabeceras OK con `cabeceras.sh`
- [ ] Datos de prueba fuera de producción; claves de producción distintas a las de pruebas
- [ ] Respaldo probado
- [ ] Política de privacidad visible si guarda datos de clientes
