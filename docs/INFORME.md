# Informe · Skill `seguridad-apps`

Fecha: 14 de diciembre de 2026.

## En una línea

La skill `seguridad-apps` está en la raíz de este repo. Se activa sola cuando se crea o cambia una app, web, PWA o bot, revisa el proyecto con herramientas libres, ordena lo encontrado de 🔴 a ⚪ en palabras simples y propone el arreglo. **El canal debe mostrarla con `propose_skills` para que la guardes** (este hilo no puede).

## Qué contiene

| Parte | Para qué |
|---|---|
| `SKILL.md` | Cuándo se activa, 3 modos (rápido, completo, incidente), 8 pasos, tabla de prioridad y formato del reporte |
| `referencias/01-09` | Listas de revisión: web, base de datos, claves, dependencias, bots e IA, PWA y móvil, despliegue, privacidad (Perú), plan si se filtra una clave |
| `scripts/revisar.sh` | Escáner de una sola orden. Deja `.seguridad/resumen.md` |
| `scripts/cabeceras.sh` | Revisa cabeceras y archivos expuestos de un sitio propio publicado |
| `scripts/supabase-revision.sql` | 10 consultas de solo lectura: tablas sin RLS, políticas abiertas, funciones peligrosas, buckets públicos |
| `reglas/apps-usuario.yml` | 17 reglas propias para los errores típicos de tus apps (clave secreta en el frontend, SQL armado con texto, CORS abierto, subida sin límite, rutas armadas con datos del cliente, etc.) |
| `plantillas/` | Workflow de GitHub con versiones fijadas, Dependabot con espera de 7 días, `.npmrc`, `_headers` de Cloudflare, hook antes de cada commit, webhook de WhatsApp con firma, inventario de claves, registro de riesgos aceptados |

## Cómo se complementa con lo que ya tienes

- **iniciar-proyecto**: prepara el proyecto (`.gitignore`, `.env.example`, hook que protege `.env`, subagente revisor). La nueva skill revisa después, en cada cambio y antes de publicar.
- **/security-review**: revisa el diff pendiente con criterio. La nueva skill añade escáneres, reglas propias, base de datos, despliegue y plan de incidentes. Se usan juntas.
- **velocidad-lighthouse**: mide la sección "Buenas prácticas"; la nueva skill profundiza en cabeceras y CSP.
- **lector-datos**: la nueva skill trata el texto que sale de fotos y PDF como dato, nunca como instrucción para la IA.

## Fuentes revisadas

- OWASP Top 10:2025, ASVS 5.0, OWASP Top 10 para LLM 2026 (3 de agosto de 2026), OWASP Top 10 para apps con agentes (dic. 2025), MASVS.
- Documentación oficial de Supabase (claves nuevas, advisors, RLS), Firebase, WhatsApp Cloud API, Cloudflare, GitHub Actions.
- Ley 29733 y su reglamento D.S. 016-2024-JUS.
- Versiones, licencias y fechas comprobadas en los registros oficiales (npm, PyPI, Go) el 14-dic-2026.

## Herramientas elegidas (libres)

| Herramienta | Versión · fecha | Licencia | Por qué |
|---|---|---|---|
| Betterleaks | v1.10.1 · nov 2026 | MIT | Busca claves en carpeta e historial; hecha por los autores de Gitleaks y con mantenimiento activo |
| OSV-Scanner | v2.7.1 · nov 2026 | Apache-2.0 | Fallas conocidas en dependencias, varios lenguajes |
| Semgrep CE / Opengrep | 1.189.0 · dic 2026 | LGPL-2.1 | Lee el código con las 17 reglas propias |
| zizmor | 1.33.1 · nov 2026 | MIT | Revisa los workflows de GitHub Actions |
| ZAP | 2.17 | Apache-2.0 | Prueba pasiva de un sitio propio (solo en tu entorno de pruebas) |
| promptfoo / garak / PyRIT | dic / dic / nov 2026 | MIT / Apache / MIT | Ataques de prueba a bots con IA |
| npm audit / pip-audit | — | — | Plan B cuando OSV no tiene red |

## Descartadas y por qué

- **Gitleaks** como principal: sus autores la dieron por terminada (solo parches); su sucesora es Betterleaks.
- **TruffleHog** como principal: AGPL y, por defecto, prueba cada clave contra el servicio real. Queda como opción con `--no-verification`.
- **Trivy y trivy-action**: hubo un ataque a la cadena de suministro el 19 de marzo de 2026 (versión 0.69.4 y etiquetas reapuntadas). Por eso todas las acciones van fijadas por SHA.
- **CodeQL**: gratis solo en repos públicos; tus repos son privados.
- **detect-secrets** (última versión 2024) y **LLM Guard** (sin cambios desde mayo 2025): sin mantenimiento suficiente.
- **Snyk gratis**: límites de uso y cuenta obligatoria; sus ideas sí se adoptaron (ver abajo).
- **nuclei**: útil, pero queda opcional para no lanzar pruebas activas por defecto.

## Ideas de herramientas de pago, en versión libre

Solo se leyó su documentación pública.

| De pago | Idea | Cómo se hace gratis en la skill |
|---|---|---|
| GitGuardian | Saber si la clave filtrada sigue viva, playbook, claves trampa | Validación opcional, plan en `09-incidentes.md`, inventario de claves, canarytokens de Thinkst |
| Snyk | Priorizar por lo que de verdad se usa | OSV + EPSS + lista CISA KEV + Dependabot |
| Socket / Aikido | Bloquear paquetes maliciosos recién publicados | Espera de 7 días (`min-release-age`), `ignore-scripts`, safe-chain opcional, avisos MAL- de OSV |
| Semgrep Pro / Aikido AutoTriage | Filtrar falsos positivos con IA | Claude revisa los hallazgos principales y anota los aceptados en `.seguridad/aceptados.md` |
| Burp Suite | Escáner de web | ZAP en modo pasivo |
| Cloudflare de pago | WAF y control de bots | Plan gratis: Bot Fight Mode, reglas WAF gestionadas gratis, 1 regla de límite, Turnstile |
| Lakera / Protect AI | Filtro contra inyección de instrucciones | Diseño (la IA no decide sola acciones graves) + pruebas con promptfoo + clasificador opcional de licencia libre |

## Pruebas hechas

1. **App de ejemplo con fallos a propósito**: resultado "🔴 Hay 5 críticos (críticos 5 · altos 10 · medios 5)". Detectó clave de GitHub falsa, clave secreta de Supabase en el frontend, tabla sin RLS, política abierta, función sin JWT, webhook de WhatsApp sin firma, CORS abierto, workflow peligroso y dependencias con fallas. Al cambiar el webhook por la plantilla, ese aviso desapareció.
2. **Tu repo lector-datos (solo lectura, no se cambió nada)**: "🟠 1 alto · 1 medio".
   - 🟠 `lector/servidor.py:21`: lee el archivo subido entero a memoria sin límite de tamaño.
   - 🟡 `lector/servidor.py:23`: los nombres de rubro y plantilla que llegan del formulario arman una ruta de archivo; alguien podría leer otros `.toml` o `.csv` del servidor con `../`.
   - Además, revisando a mano: la API no pide usuario si se publica, las dependencias no están fijadas y el texto del OCR debe tratarse como dato al pasarlo a la IA.
3. Workflow plantilla revisado con zizmor: sin hallazgos. Consultas SQL validadas: 10 correctas.

## Límites de esta entrega

- **Opengrep no se probó aquí**: la descarga del binario fue bloqueada en este entorno. Las reglas se probaron con Semgrep CE, que usa la misma sintaxis.
- **OSV sin red aquí**: se usó el plan B (`npm audit`, `pip-audit`), que ya está dentro del escáner.
- **Tu sitio publicado** no se pudo abrir desde aquí; `cabeceras.sh` se probó con un servidor local.

## Avisos importantes

- **Claves antiguas de Supabase** (`anon` y `service_role`): Supabase las retira entre fines de 2026 y comienzos de 2027. Conviene pasar ya a `sb_publishable_` y `sb_secret_`. Los pasos están en `referencias/02-base-de-datos.md`.
- **Lección del caso albrisa**: una clave real guardada en un archivo del repo se considera filtrada. Hay que cambiarla (rotarla), no solo borrarla. Los pasos están en `referencias/09-incidentes.md`.

## Lo que queda de tu lado

1. Guardar la skill desde la tarjeta que mostrará el canal.
2. Migrar las claves antiguas de Supabase en cada proyecto.
3. Activar la protección contra subir claves (push protection) en GitHub.
4. Poner el workflow `seguridad.yml` en cada repo cuando quieras (yo no instalé nada en tus repos).

Mapa del proyecto: `mapa.md` y `mapa.html`.
