# 02 · Base de datos (Supabase, Firebase) y respaldos

## Supabase: lo primero
1. **Advisors del panel** (Database > Advisors > Security; motor abierto `supabase/splinter`). Con el conector de Supabase: `get_advisors` tipo `security` (o `get_issues`). Todo ERROR es 🔴/🟠.
2. Correr `scripts/supabase-revision.sql` (solo lectura) en el SQL Editor o con el conector `execute_sql`, en el proyecto de PRUEBAS. Muestra: tablas sin RLS, políticas que dejan pasar a todos (`true`), funciones `SECURITY DEFINER` expuestas, vistas sin `security_invoker`, buckets públicos, permisos a `anon`.
3. **Claves nuevas.** Supabase reemplaza `anon`/`service_role` (JWT) por `sb_publishable_...` y `sb_secret_...`. Las claves legacy se retiran (Supabase dice "finales de 2026 / inicios de 2027, por confirmar"): migrar ya en cada app. Pasos: crear las nuevas en Settings > API Keys → publishable en el frontend → secret en backend/Edge Functions → revisar crons, webhooks y `pg_net` → desactivar las legacy.

## Reglas de oro
- RLS activado en TODAS las tablas del esquema expuesto, con políticas por rol y por dueño (`auth.uid() = user_id`). Una política `using (true)` en tabla con datos de clientes = 🔴.
- Separar `select`, `insert`, `update`, `delete`; en `update` usar `using` y `with check` (si no, un usuario puede cambiar el dueño de la fila).
- Roles en una tabla propia o en `app_metadata` (la pone el servidor). Nunca decidir permisos con `user_metadata`: el usuario la puede editar.
- La clave secreta / `service_role` salta RLS: solo en Edge Functions o servidor, jamás en el frontend, en una PWA ni en un bot que corra en el celular.
- Funciones `SECURITY DEFINER`: en un esquema no expuesto, con `set search_path = ''`, y revocar `execute` a `anon`/`authenticated` si no deben llamarla.
- Vistas: `with (security_invoker = on)` para que respeten RLS.
- Precios, stock y totales: calcular en la BD (función o trigger), no confiar en lo que manda el cliente.
- Desactivar la Data API o mover tablas internas a un esquema no expuesto si no se usan desde la app.
- Storage: buckets privados para comprobantes, boletas, DNI, fotos de personas; políticas por carpeta del usuario.
- Auth: confirmar correo, contraseña mínima 8+ con chequeo de filtradas (Auth > Password security), MFA para la cuenta dueña del proyecto y de la organización, CAPTCHA (Turnstile) en registro/login si es público.
- Red: Network Restrictions y SSL obligatorio para conexiones directas a Postgres.

## Firebase (albrisa)
- `firestore.rules` y `storage.rules` nunca con `allow read, write: if true;` ni con `if request.time < timestamp...` (regla de prueba que caduca).
- Exigir `request.auth != null` y comparar `request.auth.uid` con el dueño del documento; validar campos con `request.resource.data`.
- La config web (`apiKey AIza...`) es pública por diseño, pero restringirla por dominio y API en Google Cloud; activar App Check.
- La cuenta de servicio (`firebase-adminsdk`, `serviceAccountKey.json`) es secreta: nunca en el repo. Si estuvo, rotarla (ver `09-incidentes.md`).

## Respaldos
- Regla 3-2-1: 3 copias, 2 lugares distintos, 1 fuera de la cuenta principal. Cifrados (age o `openssl enc -aes-256-gcm`/`gpg`) con frase guardada fuera del repo.
- Probar restaurar una vez al mes en un proyecto de pruebas: un respaldo que no se restaura no existe.
- Los respaldos y exportaciones `.sql`/`.csv` nunca van al repo (ya están en el `.gitignore` de `iniciar-proyecto`).

## Probar que RLS funciona (punto 11.4 de la skill)
Revisar las políticas no basta: hay que pedir los datos como lo haría un extraño.
1. **Como extraño (clave publishable/anon, sin sesión).** Para cada tabla con datos de clientes, pagos o stock:
   `curl -s "$SUPABASE_URL/rest/v1/<tabla>?select=*&limit=1" -H "apikey: $SUPABASE_PUBLISHABLE_KEY"`
   Debe responder `[]` o 401/403. Si devuelve filas → 🔴. La clave publishable es pública, pero tómala de `.env.example`/panel, nunca la secreta.
2. **Como otro usuario.** Inicia sesión con un usuario de prueba A, copia una petición de una fila de B (cambia el id) y repítela con el token de A. Si ve, cambia o borra la fila de B → 🔴. Igual con `insert` poniendo `user_id` de B.
3. **Pruebas automáticas (opcional, recomendado en apps con pagos):** `supabase test db` con pgTAP (los helpers de basejump sirven de ejemplo, pero no se actualizan desde 2024: copiar solo las funciones de crear usuario y cambiar de rol). Una prueba por tabla: anon no ve nada, A no ve lo de B, A no cambia el dueño. Corren en local o en CI sin tocar producción.
4. **Postgres Language Server** (`postgres-language-server check`, MIT, de supabase-community): sin base revisa sintaxis y reglas de las migraciones; con la base local de Supabase corre además los advisors de seguridad (splinter). El hook de calidad lo usa en cada `.sql` editado con `--disable-db`.
