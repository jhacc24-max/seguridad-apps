# Inventario de secretos (SIN valores)
Guardar como .seguridad/inventario-secretos.md. Nunca escribir aquí una clave.

| Nombre (variable) | Servicio | Dónde se usa | Pública o secreta | Dónde rotarla | Última rotación |
|---|---|---|---|---|---|
| SUPABASE_URL | Supabase | frontend | pública | — | — |
| SUPABASE_PUBLISHABLE_KEY | Supabase | frontend | pública | Settings > API Keys | |
| SUPABASE_SECRET_KEY | Supabase | Edge Functions | secreta | Settings > API Keys | |
| WHATSAPP_TOKEN | Meta | Edge Function del bot | secreta | Business Settings > System users | |
| WHATSAPP_APP_SECRET | Meta | verificación de webhook | secreta | App > Settings > Basic | |
