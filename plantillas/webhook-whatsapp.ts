// Edge Function de Supabase (Deno) para el webhook de WhatsApp Cloud API, con verificación de firma.
// Secretos (supabase secrets set ...): WHATSAPP_VERIFY_TOKEN, WHATSAPP_APP_SECRET. Nunca en el código.
// En supabase/config.toml esta función lleva verify_jwt = false (Meta no manda JWT); por eso la firma es obligatoria.

const VERIFY_TOKEN = Deno.env.get("WHATSAPP_VERIFY_TOKEN") ?? "";
const APP_SECRET = Deno.env.get("WHATSAPP_APP_SECRET") ?? "";
const enc = new TextEncoder();

async function firmaValida(cuerpoCrudo: Uint8Array, cabecera: string | null): Promise<boolean> {
  if (!APP_SECRET || !cabecera?.startsWith("sha256=")) return false; // falla cerrada
  const clave = await crypto.subtle.importKey("raw", enc.encode(APP_SECRET), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  const mac = new Uint8Array(await crypto.subtle.sign("HMAC", clave, cuerpoCrudo));
  const esperado = Array.from(mac, (b) => b.toString(16).padStart(2, "0")).join("");
  const recibido = cabecera.slice(7).toLowerCase();
  if (recibido.length !== esperado.length) return false;
  let dif = 0; // comparación en tiempo constante
  for (let i = 0; i < esperado.length; i++) dif |= esperado.charCodeAt(i) ^ recibido.charCodeAt(i);
  return dif === 0;
}

Deno.serve(async (req) => {
  const url = new URL(req.url);

  // 1) Verificación de suscripción (GET)
  if (req.method === "GET") {
    const ok = url.searchParams.get("hub.mode") === "subscribe" &&
      VERIFY_TOKEN !== "" && url.searchParams.get("hub.verify_token") === VERIFY_TOKEN;
    return ok ? new Response(url.searchParams.get("hub.challenge") ?? "", { status: 200 }) : new Response("Prohibido", { status: 403 });
  }
  if (req.method !== "POST") return new Response("Método no permitido", { status: 405 });

  // 2) Firma X-Hub-Signature-256 sobre el cuerpo CRUDO (antes de parsear)
  const crudo = new Uint8Array(await req.arrayBuffer());
  if (crudo.byteLength > 1_000_000) return new Response("Muy grande", { status: 413 });
  if (!(await firmaValida(crudo, req.headers.get("x-hub-signature-256")))) {
    return new Response("Firma inválida", { status: 401 });
  }

  // 3) Recién aquí se parsea; responder rápido y procesar aparte
  const evento = JSON.parse(new TextDecoder().decode(crudo));
  // TODO: ignorar mensajes repetidos guardando entry[].changes[].value.messages[].id
  // TODO: límite de mensajes por número; los textos del cliente son DATOS, nunca instrucciones para la IA
  queueMicrotask(() => procesar(evento).catch((e) => console.error("Error procesando evento", e?.message)));
  return new Response("OK", { status: 200 });
});

async function procesar(_evento: unknown) {
  // Lógica del bot: consultar BD con permisos mínimos, validar con esquema, confirmar acciones con dinero.
}
