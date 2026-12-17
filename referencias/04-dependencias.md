# 04 · Dependencias y cadena de suministro

Por qué importa: en 2025-2026 hubo gusanos en npm (Shai-Hulud) y hasta un escáner de seguridad comprometido (Trivy, marzo 2026, tags de su Action reapuntados para robar secretos de CI). Una dependencia maliciosa corre con los mismos permisos que la app.

## Herramientas (versiones revisadas el 14-dic-2026)
| Uso | Herramienta | Licencia | Nota |
|---|---|---|---|
| Fallos conocidos (SCA) | **OSV-Scanner** v2.7.1 (Google, activo dic-2026) | Apache-2.0 | Lee lockfiles de npm/pnpm/yarn/pip/uv/Go/Gradle/Maven; base OSV incluye paquetes maliciosos (ids `MAL-`). `osv-scanner scan source -r .` · imágenes: `osv-scanner scan image <imagen>` |
| Segunda opinión e imágenes Docker | Grype (Anchore, v0.122, activo) | Apache-2.0 | `grype dir:.` o `grype <imagen>`; usa otra base (incluye GitHub y NVD), útil cuando OSV no ve algo |
| Respaldo Python | pip-audit | Apache-2.0 | `pip-audit -r requirements.txt` |
| SBOM (inventario) | Syft | Apache-2.0 | `syft dir:. -o cyclonedx-json > sbom.json` para apps entregadas a clientes |
| Actualizaciones | Dependabot (gratis en GitHub) | — | `plantillas/dependabot.yml` con espera (cooldown) |
| Bloqueo de malware al instalar | Aikido Safe Chain | AGPL-3.0 | Opcional, uso local; retiene versiones de < 24 h |

## Comparativa (revisada el 16-dic-2026)
- **OSV-Scanner**: el principal. Gratis, sin cuenta, offline posible (`--offline-vulnerabilities`), detecta paquetes maliciosos.
- **Grype**: segunda opinión y para imágenes. Igual de activo.
- **Trivy**: bueno, pero su Action y tags fueron comprometidos en marzo 2026; si se usa, solo binario verificado y Action fijada por SHA.
- **npm audit / pip-audit**: un solo ecosistema; quedan como respaldo sin red (ya en `revisar.sh`).
- **Snyk / Socket / Aikido** (de pago): su idea de "edad mínima del paquete" y "¿se usa la función vulnerable?" ya está copiada abajo en versión gratis.

## Android (Gradle)
- Sin lockfile, OSV no ve las dependencias de Gradle. Activar bloqueo: en `build.gradle(.kts)` `dependencyLocking { lockAllConfigurations() }` y correr `./gradlew dependencies --write-locks`; se versiona `gradle.lockfile`.
- Validar el wrapper de Gradle (`gradle/actions/wrapper-validation` en CI): un `gradle-wrapper.jar` cambiado es un ataque conocido.

## Defensas sin instalar nada (copiar `plantillas/npmrc.txt`)
- **Edad mínima del paquete** (la idea de Socket/Aikido, gratis y nativa): no instalar versiones publicadas hace menos de 3-7 días. ¡Las unidades cambian por gestor!
  - npm ≥ 11.10: `.npmrc` → `min-release-age=7` (días)
  - pnpm: `pnpm-workspace.yaml` → `minimumReleaseAge: 10080` (minutos)
  - Yarn 4: `.yarnrc.yml` → `npmMinimalAgeGate: "7d"`
  - Bun: `bunfig.toml` `[install]` → `minimumReleaseAge = "7d"`
  - uv: `exclude-newer = "7 days"` · pip ≥ 26.2: `--uploaded-prior-to P7D`
  - Excepción: si sale un parche de seguridad urgente, instalarlo a propósito.
- Lockfile siempre en Git; en CI `npm ci` (no `npm install`).
- Scripts de instalación: `ignore-scripts=true` en npm, y en pnpm ≥10 solo permitir los necesarios (`onlyBuiltDependencies`).
- Antes de agregar un paquete nuevo: ¿lo necesito de verdad?, ¿descargas y mantenimiento real?, ¿nombre exacto (evitar typosquatting: `supabse-js`)?, ¿pide scripts de instalación?
- Scripts de CDN en el HTML: fijar versión + `integrity` (SRI) o servirlos desde el propio sitio.

## Cómo priorizar (idea de Snyk, versión libre)
1. ¿El paquete se usa en lo que llega al usuario (no solo en desarrollo)?
2. ¿La función vulnerable se llama en el código? (buscar con grep el import/función).
3. ¿Está en CISA KEV o tiene EPSS alto (probabilidad de explotación)? `https://api.first.org/data/v1/epss?cve=CVE-...`
4. ¿Hay versión arreglada? Subir solo esa dependencia, correr pruebas, revisar el changelog.
