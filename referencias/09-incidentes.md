# 09 · Plan si se filtra una clave o datos

Orden: **contener → rotar → revisar uso → limpiar → aprender.** Hacerlo en el mismo día. No esperar a "ver si alguien la usó".

## 1. Contener (minutos)
- Si es un repo público, pasarlo a privado mientras tanto.
- Si la clave permite gastar (IA, SMS, pagos, nube): pausar o poner tope de gasto en el panel del proveedor.

## 2. Rotar (dónde hacer clic)
| Servicio | Pasos |
|---|---|
| Supabase secret/service_role | Settings > API Keys: crear nueva secret key, cambiarla en Edge Functions/servidor (`supabase secrets set`), luego revocar la vieja. Con claves legacy: migrar a las nuevas y desactivar las legacy. Si se filtró la contraseña de Postgres: Database > Settings > Reset password. |
| Firebase cuenta de servicio | Google Cloud Console > IAM > Cuentas de servicio > la cuenta `firebase-adminsdk` > Claves: crear nueva, cambiarla en el backend, **borrar** la vieja. |
| Firebase config web (AIza) | Google Cloud > APIs y servicios > Credenciales: restringir por sitios (HTTP referrers) y por APIs; activar App Check. |
| WhatsApp / Meta | Business Settings > System users: regenerar token; en la app de Meta: restablecer App Secret; cambiar verify token. |
| GitHub token | Settings > Developer settings > Tokens: revocar y crear uno nuevo con vencimiento. |
| Cloudflare | My Profile > API Tokens: rodar o borrar el token. |
| Claves de IA | Panel del proveedor > API keys: borrar y crear; poner límite de gasto. |
| Correo (SMTP/SendGrid) | Revocar la clave y crear otra; revisar si se enviaron correos no reconocidos. |

## 3. Revisar uso (horas)
- Logs del proveedor desde la fecha del commit: Supabase (API/Auth logs), Google Cloud (Logs de auditoría), facturación de IA/nube, mensajes enviados por WhatsApp.
- En Supabase: usuarios nuevos raros, filas borradas o cambiadas en tablas de pagos/precios/roles.

## 4. Limpiar
- Quitar el archivo y agregarlo al `.gitignore` (PR). Para sacarlo del historial: `git filter-repo --path archivo --invert-paths` y push forzado **solo con su sí** (reescribe historia y afecta a quien tenga copias). Aunque se limpie, la clave ya se considera robada: la rotación es lo que protege.
- Pedir a GitHub limpiar cachés de vistas si el repo fue público.

## 5. Aprender
- Anotar en `.seguridad/incidentes.md`: fecha, qué se filtró (sin el valor), cómo, qué se rotó, qué se cambió para que no vuelva (hook pre-commit, push protection, inventario de secretos).
- Si hubo datos de clientes expuestos: ver `08-privacidad.md` (aviso a autoridad y afectados).
