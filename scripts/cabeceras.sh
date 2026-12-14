#!/usr/bin/env bash
# Revisa cabeceras de seguridad, HTTPS y archivos expuestos de un sitio DEL USUARIO.
# Solo peticiones normales (GET/HEAD), sin ataques. Nunca usarlo contra sitios ajenos.
# Uso: bash cabeceras.sh https://su-dominio.com
set -uo pipefail
URL="${1:?Uso: cabeceras.sh https://su-dominio}"; URL="${URL%/}"
H=$(curl -sS -m 20 -D - -o /dev/null -L "$URL") || { echo "No se pudo abrir $URL"; exit 1; }
ok(){ echo "✅ $1"; }; mal(){ echo "$1"; }
tiene(){ grep -qi "^$1:" <<<"$H"; }
echo "# Cabeceras de $URL"
tiene strict-transport-security && ok "HSTS" || mal "🟠 Falta Strict-Transport-Security (HSTS)"
if tiene content-security-policy; then
  CSP=$(grep -i '^content-security-policy:' <<<"$H" | tail -1)
  ok "CSP presente"
  grep -qi "unsafe-eval" <<<"$CSP" && mal "🟡 La CSP permite 'unsafe-eval'"
  grep -qi "unsafe-inline" <<<"$CSP" && mal "🟡 La CSP permite 'unsafe-inline' en scripts o estilos"
  grep -qi "frame-ancestors" <<<"$CSP" || tiene x-frame-options || mal "🟡 Sin frame-ancestors ni X-Frame-Options (clickjacking)"
else mal "🟡 Falta Content-Security-Policy"; fi
tiene x-content-type-options && ok "nosniff" || mal "⚪ Falta X-Content-Type-Options: nosniff"
tiene referrer-policy && ok "Referrer-Policy" || mal "⚪ Falta Referrer-Policy"
tiene permissions-policy && ok "Permissions-Policy" || mal "⚪ Falta Permissions-Policy"
grep -qi '^access-control-allow-origin: \*' <<<"$H" && mal "🟡 CORS abierto (*) en la página principal"
grep -qiE '^(server|x-powered-by): .*[0-9]' <<<"$H" && mal "⚪ El servidor anuncia su versión: $(grep -iE '^(server|x-powered-by):' <<<"$H" | tr -d '\r' | tr '\n' ' ')"
grep -i '^set-cookie:' <<<"$H" | grep -viq 'secure' && mal "🟠 Hay cookies sin Secure"
# HTTP debe redirigir a HTTPS
if [[ "$URL" == https://* ]]; then
  C=$(curl -s -m 15 -o /dev/null -w '%{http_code}' "http://${URL#https://}")
  [[ "$C" =~ ^30[178]$ ]] && ok "HTTP redirige a HTTPS" || mal "🟠 http:// no redirige a https:// (código $C)"
fi
# Archivos que nunca deben verse (200 con contenido = problema)
for R in /.env /.env.local /.env.production /.git/HEAD /.git/config /backup.sql /config.json /.DS_Store /serviceAccountKey.json; do
  read -r C T <<<"$(curl -s -m 15 -o /tmp/_cab_body -w '%{http_code} %{content_type}' "$URL$R")"
  if [[ "$C" == 200 ]] && ! grep -qi 'text/html' <<<"$T"; then mal "🔴 Expuesto: $URL$R (código 200, $T)"; fi
done
rm -f /tmp/_cab_body
# Mapas de código fuente (revelan el código original)
grep -qsi 'sourcemappingurl' <(curl -s -m 15 "$URL" | grep -oE 'src="[^"]+\.js"' | head -3 | sed -E 's/src="([^"]+)"/\1/' | while read -r J; do [[ "$J" == http* ]] || J="$URL/${J#/}"; curl -s -m 15 "$J" | tail -c 300; done) && mal "⚪ Los .js publicados traen sourcemap: desactivar en producción si el código no debe verse"
echo "Listo. Para un escaneo pasivo más completo (solo sitio propio): ZAP baseline (ver referencias/01-web.md)."
