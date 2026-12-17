# 12 · Skills, MCP, hooks y plugins de terceros

Corren con sus permisos: pueden leer sus archivos, sus claves de `.env` (si no están bloqueadas) y usar su red.

1. **Antes de instalar** una skill, MCP o plugin de GitHub: leer `SKILL.md`, los scripts y los hooks que trae. Desconfiar si pide red, tokens o `curl | sh` sin motivo claro, o si el texto le da órdenes a Claude que no tienen que ver con su tarea.
2. **Fijar versión:** clonar en un commit (`git checkout <sha>`), no la rama `main` viva.
3. **Escáneres gratis (Apache-2.0, activos dic-2026):** `cisco-ai-defense/skill-scanner` para skills y `snyk/agent-scan` (antes mcp-scan de Invariant) para servidores MCP y descripciones de herramientas con instrucciones escondidas. Úsalos como apoyo, no como garantía.
4. **Hooks de un repo clonado:** un `.claude/settings.json` ajeno corre comandos solos. Leerlo antes de abrir Claude Code en ese repo. Los hooks propios (calidad, bloquear-env) viven en sus repos o en `~/.claude`.
5. **Permisos mínimos:** conectores con solo lo que necesitan; Supabase de pruebas, nunca producción; tokens con vencimiento.
6. **Revisar una vez al mes** la lista de skills, MCP y plugins instalados y quitar los que no usa.
