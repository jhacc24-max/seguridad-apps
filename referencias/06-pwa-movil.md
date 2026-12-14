# 06 · PWA y apps móviles

Base: OWASP MASVS 2 (si se empaqueta como app Android/iOS) y buenas prácticas de PWA.

## PWA
- Service worker: no cachear respuestas con datos personales ni respuestas de la API autenticada; limpiar caché al cerrar sesión.
- `localStorage`/`IndexedDB` no son caja fuerte: nada de claves secretas; tokens de sesión con vida corta (Supabase refresca solo).
- PIN local (app de tarjetas, botica): no es seguridad del servidor; los datos sensibles deben seguir protegidos por RLS. Bloquear tras 5 intentos y guardar el PIN como hash con sal (PBKDF2 de WebCrypto), nunca en texto.
- Notificaciones push: el contenido no debe incluir datos sensibles (se ven en la pantalla bloqueada).
- Permisos (cámara para escáner, ubicación para mapas): pedirlos solo al usarlos y declararlos en `Permissions-Policy`.
- Manifest y `start_url` en el mismo origen; HTTPS obligatorio.

## App Android/iOS (MASVS resumido)
- STORAGE: datos sensibles en Keystore/Keychain; nada sensible en logs.
- CRYPTO: no inventar cifrado; usar el del sistema.
- AUTH: la decisión de acceso la toma el servidor.
- NETWORK: solo HTTPS; sin aceptar certificados inválidos.
- PLATFORM: deep links y WebViews validan origen; WebView sin JavaScript si no hace falta.
- CODE: dependencias al día; no incluir claves en el APK (se extraen en minutos).
- RESILIENCE: solo si hay dinero de por medio (detección de root, ofuscación).
- PRIVACY: pedir solo los datos necesarios y explicarlo.
