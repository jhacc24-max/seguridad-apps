# 08 · Privacidad de datos de clientes (Perú)

Marco: Ley 29733 de Protección de Datos Personales y su Reglamento (D.S. 016-2024-JUS, vigente desde 2025). Confirmar detalles con la ANPD o un abogado si la app maneja datos de salud (botica) o volúmenes grandes; esto es una guía práctica, no asesoría legal.

## Qué aplicar en cada app
- **Solo lo necesario:** si para un pedido basta nombre y teléfono, no pedir DNI ni fecha de nacimiento.
- **Consentimiento informado:** texto corto en el formulario o en el primer mensaje del bot: qué datos, para qué, cuánto tiempo, cómo pedir que se borren.
- **Datos sensibles** (salud en la botica: recetas, medicamentos por cliente): acceso solo a quien atiende, nunca en el prompt de un bot ni en reportes compartidos; preferir guardar ventas sin nombre del paciente.
- **Derechos ARCO** (acceso, rectificación, cancelación, oposición): tener una forma simple de atenderlos (correo o WhatsApp) y poder borrar/anonimizar a un cliente.
- **Banco de datos:** si la app guarda datos de clientes de un negocio, evaluar si corresponde inscribir el banco de datos ante la autoridad.
- **Encargados:** Supabase, Cloudflare, Meta (WhatsApp) y proveedores de IA tratan datos por cuenta del negocio: elegir regiones y planes que no usen los datos para entrenar.
- **Retención:** borrar o anonimizar lo viejo (p. ej. pedidos > 2 años) con una tarea programada.
- **Exportaciones (Excel, PDF):** sin datos personales salvo que hagan falta; si se comparten por WhatsApp, con contraseña o solo totales.
- **Fotos y documentos** (boletas, cotizaciones, comprobantes de Yape): bucket privado; recortar o tapar datos que no se usan.
- **Brecha:** si se filtran datos de clientes, seguir `09-incidentes.md` y evaluar el aviso a la autoridad y a los afectados.
