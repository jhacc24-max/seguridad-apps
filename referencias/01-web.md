# 01 · Web, API y login (seguridad externa)

Base: OWASP Top 10:2025 y OWASP ASVS 5.0 (nivel 1 para todas, nivel 2 si hay pagos o datos personales).

## OWASP Top 10:2025 aplicado a sus apps
| Código | Riesgo | Qué revisar en una PWA con Supabase/Firebase |
|---|---|---|
| A01 | Control de acceso roto | Cada consulta filtrada por RLS/reglas, no por el frontend. Probar con otro usuario: ¿ve pedidos ajenos cambiando un id en la URL? Rutas de admin protegidas en el servidor. Nombres de archivo, carpeta, rubro o plantilla que manda el cliente: validar contra una lista blanca (evita `../`). |
| A02 | Mala configuración | Cabeceras (abajo), CORS, modo debug apagado, listados de carpetas, `/.env` o `/.git/` accesibles, mensajes de error con stack. |
| A03 | Cadena de suministro | Ver `04-dependencias.md` y `07-despliegue.md`. |
| A04 | Fallos criptográficos | HTTPS siempre (HSTS), contraseñas solo vía Supabase/Firebase Auth (nunca guardarlas a mano), tokens aleatorios con `crypto.randomUUID()`/`crypto.getRandomValues`, nunca `Math.random()` para algo secreto. |
| A05 | Inyección | SQL con parámetros (nunca concatenar texto del usuario); XSS: no usar `innerHTML`, `outerHTML`, `document.write`, `eval`, `new Function`, `dangerouslySetInnerHTML` con datos del usuario; si hace falta HTML, DOMPurify. Fórmulas en Excel exportado: si una celda empieza con `= + - @`, anteponer `'`. |
| A06 | Diseño inseguro | Reglas de negocio en el servidor: precio, stock, descuento y total se calculan en BD/Edge Function, no se aceptan del cliente. Límites (cantidad máx., montos). |
| A07 | Fallos de autenticación | Límite de intentos, MFA para el dueño/admin, sesión que expira, cierre de sesión que invalida, recuperación de cuenta sin filtrar si el correo existe, PIN de 6+ dígitos con bloqueo tras intentos. |
| A08 | Integridad de software/datos | Webhooks firmados, actualizaciones de la PWA desde el mismo origen, sin scripts de CDN sin `integrity` (SRI). |
| A09 | Registro y alertas | Guardar quién/cuándo cambió pagos, precios, roles y stock (tabla de auditoría). Alertas de Supabase/Cloudflare activadas. Nunca registrar claves, tokens ni datos completos de tarjeta. |
| A10 | Manejo de excepciones | Errores que fallan cerrados (si falla la verificación, se niega), mensajes genéricos al usuario, detalle solo en el log. |

## Cabeceras mínimas (copiar `plantillas/_headers` en Cloudflare Pages)
- `Strict-Transport-Security: max-age=31536000; includeSubDomains`
- `Content-Security-Policy`: empezar con `default-src 'self'`; añadir solo los dominios usados (`*.supabase.co` en `connect-src`, fuentes, mapas). Evitar `'unsafe-inline'` y `'unsafe-eval'`. Probar primero con `Content-Security-Policy-Report-Only`.
- `X-Content-Type-Options: nosniff` · `Referrer-Policy: strict-origin-when-cross-origin` · `Permissions-Policy` (apagar cámara/micrófono/geolocalización salvo que la app los use, p. ej. escáner o mapa) · `frame-ancestors 'none'` en la CSP (evita clickjacking).
- Cookies propias: `Secure; HttpOnly; SameSite=Lax`.

## CORS
- Nunca `Access-Control-Allow-Origin: *` junto con credenciales o en APIs que cambian datos. Lista blanca de dominios propios.
- Edge Functions de Supabase: responder CORS solo al dominio de la app.

## Límite de peticiones y bots
- Supabase Auth trae límites (revisar en Auth > Rate Limits). Para Edge Functions y formularios públicos: límite por IP/usuario (tabla o KV) y Cloudflare Turnstile (gratis) en registro, login y formularios de contacto/pedido.
- Cloudflare plan gratis: activar Bot Fight Mode, reglas WAF gestionadas gratuitas y una regla de rate limiting para `/login` o la API (verificar cuántas reglas da su plan en el panel).

## Subida de archivos (fotos de productos, boletas, comprobantes)
- Validar tipo real y tamaño en el servidor (límite antes de leer todo a memoria, p. ej. 15 MB; en FastAPI leer por partes o revisar `Content-Length`); renombrar con id aleatorio; bucket privado + URL firmada con vencimiento corto si hay datos personales; quitar metadatos EXIF (GPS) de fotos de clientes.

## Pruebas dinámicas (solo sitio propio, de pruebas, con su sí)
- ZAP baseline (pasivo, no ataca): `docker run --rm -t zaproxy/zap-stable zap-baseline.py -t https://pruebas.su-dominio -r zap.html`.
- Escaneo activo de ZAP (`zap-full-scan.py`) solo en entorno de pruebas sin datos reales.
- Prueba manual clave: entrar con usuario A, copiar la petición de Supabase de un pedido y repetirla con el token de usuario B. Si responde datos de A, es 🔴.
