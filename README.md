# seguridad-apps

Archivos de apoyo de la skill `seguridad-apps`: revisión de seguridad para apps, webs, PWA y bots.

- `SKILL.md`: instrucciones de la skill.
- `scripts/revisar.sh`: escáner de una sola orden (claves, dependencias, código, base de datos, workflows). Deja `.seguridad/resumen.md` en el proyecto revisado.
- `scripts/cabeceras.sh`: cabeceras y archivos expuestos de un sitio propio publicado.
- `scripts/supabase-revision.sql`: consultas de solo lectura para Supabase.
- `reglas/apps-usuario.yml`: 17 reglas para Semgrep u Opengrep.
- `referencias/`: listas de revisión por tema.
- `plantillas/`: workflow de GitHub, Dependabot, `.npmrc`, `_headers`, hook y webhook de WhatsApp.
- `docs/INFORME.md`: qué se eligió, qué se descartó y por qué. `docs/mapa.md`: mapa del proyecto.

Uso: `bash scripts/revisar.sh <carpeta-del-proyecto>` (añade `--completo` para la revisión completa).
