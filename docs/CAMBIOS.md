# Cambios en seguridad-apps (16-dic-2026)

Base: repo jhacc24-max/seguridad-apps (commit 1d39e55) y la skill instalada. Subido al repo el 17-dic-2026.

## Números
- Todos los puntos van numerados del 1 al 31 (con subpuntos como 9.4 u 11.2). En el informe cada hallazgo dice su número, así vas directo.

## Lo que pediste revisar
- Dependencias (punto 10): ya usaba OSV-Scanner. Comparé las activas: OSV-Scanner sigue como principal; sumé Grype como segunda opinión y para imágenes Docker; Trivy solo con versión fija (tuvo un incidente de cadena de suministro). Agregué Android (Gradle): bloqueo de versiones y validación del gradle wrapper.
- RLS de Supabase (punto 11): ya revisaba Advisors y el script SQL. Faltaba probarlo de verdad: agregué 11.4, consultar con la clave pública esperando vacío o 401, y usuario A contra usuario B, con pruebas pgTAP opcionales.

## Temas que faltaban y agregué
- 17 Servidor, VM y Docker (Oracle, Cloudflare Tunnel, SSH con llave, contenedores sin root).
- 18 Android, Capacitor e iOS (keystore, manifest, tráfico sin cifrar, claves en el APK).
- 19 Windows y Excel con macros (claves en VBA, macros firmadas, archivos recibidos).
- 20 Skills, MCP, hooks y plugins de terceros (leer antes de instalar, versión fija, escáneres).
- 21 Tope y alertas de gasto en servicios con pago por uso.
- 31 Error de seguridad repetido: proponer regla Opengrep antes de agregarla.

## Archivos
- SKILL.md reescrito con la numeración.
- referencias/02-base-de-datos.md: sección "Probar que RLS funciona".
- referencias/04-dependencias.md: comparativa, Grype y Android.
- referencias/10-servidores-contenedores.md, 11-android-windows-excel.md, 12-agentes-y-herramientas.md: nuevos.
- scripts/revisar.sh: sección 7 (Android, Docker y macros). Probado: detecta debuggable, tráfico sin cifrar, contenedor como root, clave en ENV y clave en VBA.

## Para revisar
- plantillas/seguridad.yml fija betterleaks v1.10.1 y ya salió la v2.0.3: conviene actualizarla en el repo.
- Las claves detectadas por el hook de calidad se avisan con el mismo criterio que esta skill (punto 24: nunca mostrar la clave completa).
