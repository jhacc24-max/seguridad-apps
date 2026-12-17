#!/usr/bin/env bash
# Revisión automática de seguridad de un proyecto (app, web o bot) del usuario.
# Uso: bash revisar.sh [carpeta] [--completo]
# Escribe .seguridad/resumen.md (lo único que hay que leer) y los reportes crudos (.json) al lado.
# Nunca imprime secretos: Betterleaks corre con --redact.
# Salida: 0 sin críticos ni altos · 1 hay altos · 2 hay críticos.
set -uo pipefail

DIR="$(cd "${1:-.}" && pwd)"
COMPLETO=0; [[ "${2:-}" == "--completo" ]] && COMPLETO=1
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REGLAS="$AQUI/../reglas/apps-usuario.yml"
OUT="$DIR/.seguridad"; mkdir -p "$OUT"
printf '*.json\n*.sarif\n*.txt\n' > "$OUT/.gitignore"
RES="$OUT/resumen.md"
CRIT=0; ALTO=0; MEDIO=0; FALTAN=()

linea(){ echo "$1" >> "$RES"; }
hallazgo(){ # nivel texto
  case "$1" in critico) CRIT=$((CRIT+1)); linea "- 🔴 $2";; alto) ALTO=$((ALTO+1)); linea "- 🟠 $2";;
    medio) MEDIO=$((MEDIO+1)); linea "- 🟡 $2";; *) linea "- ⚪ $2";; esac; }
tiene(){ command -v "$1" >/dev/null 2>&1; }

echo "# Revisión de seguridad · $(basename "$DIR") · $(date '+%Y-%m-%d %H:%M')" > "$RES"
linea ""

# 1. Base del proyecto (la deja iniciar-proyecto)
linea "## 1. Base del proyecto"
if [[ -d "$DIR/.git" ]]; then
  ENVS=$(git -C "$DIR" ls-files | grep -E '(^|/)\.env($|\.)' | grep -vE '\.example$|\.sample$|\.template$' || true)
  [[ -n "$ENVS" ]] && hallazgo critico "Archivo .env versionado en Git: $(echo $ENVS | tr '\n' ' ') → rotar sus claves y sacarlo (09-incidentes.md)"
  SENS=$(git -C "$DIR" ls-files | grep -iE '(serviceAccount.*\.json|credencial|credentials?\.(json|txt)|\.pem$|\.p12$|\.key$|id_rsa|\.keystore$|\.jks$|\.dump$|(backup|respaldo|dump|export)[^/]*\.(sql|csv|json|xlsx)$)' || true)
  [[ -n "$SENS" ]] && hallazgo alto "Archivos con nombre sensible en Git (revisar si tienen claves o datos): $(echo $SENS | tr '\n' ' ')"
else
  linea "- ⚪ No es un repo Git: se revisan solo los archivos actuales."
fi
grep -qsE '^\.env' "$DIR/.gitignore" || hallazgo alto ".gitignore no excluye .env (copiar assets/gitignore.txt de iniciar-proyecto)"
[[ -f "$DIR/.env.example" ]] || linea "- ⚪ Falta .env.example (lista de variables con valores falsos)"
[[ -f "$DIR/.claude/hooks/bloquear-env.js" ]] || linea "- ⚪ Falta el hook que protege .env (iniciar-proyecto)"
linea ""

# 2. Secretos
linea "## 2. Secretos (Betterleaks)"
if tiene betterleaks; then
  betterleaks dir "$DIR" --redact --no-banner -l error -f json -r "$OUT/secretos-actuales.json" --exit-code 0 >/dev/null 2>&1
  [[ -d "$DIR/.git" ]] && betterleaks git "$DIR" --redact --no-banner -l error -f json -r "$OUT/secretos-historial.json" --exit-code 0 >/dev/null 2>&1
  python3 -I - "$OUT" "$DIR" >> "$RES" <<'PY'
import json,sys,os
out,base=sys.argv[1],sys.argv[2]; hall={}
for nombre,donde in (("secretos-actuales.json","archivo actual"),("secretos-historial.json","historial de Git")):
    p=os.path.join(out,nombre)
    if not os.path.exists(p): continue
    try: datos=json.load(open(p))
    except Exception: continue
    for f in datos or []:
        ruta=f.get("File","");ruta=os.path.relpath(ruta,base) if os.path.isabs(ruta) else ruta
        clave=(f.get("RuleID"),ruta,f.get("StartLine"))
        h=hall.setdefault(clave,set()); h.add(donde+(f" commit {f['Commit'][:7]}" if f.get("Commit") else ""))
n=len(hall)
for i,((regla,ruta,lin),dondes) in enumerate(hall.items()):
    if i==15: print(f"- … y {n-15} más en secretos-*.json"); break
    print(f"- 🔴 {regla} en {ruta}:{lin} ({', '.join(sorted(dondes))}) → rotar y sacar del repo")
if n==0: print("- ✅ Sin secretos detectados")
open(os.path.join(out,"_n_secretos.txt"),"w").write(str(n))
PY
  CRIT=$((CRIT+$(cat "$OUT/_n_secretos.txt" 2>/dev/null || echo 0)))
else FALTAN+=("betterleaks: go install github.com/betterleaks/betterleaks@latest (o binario de su release)"); linea "- ⚠️ Betterleaks no instalado"; fi
linea ""

# 3. Dependencias
linea "## 3. Dependencias (OSV-Scanner)"
if tiene osv-scanner; then
  osv-scanner scan source -r "$DIR" -f json --output-file "$OUT/dependencias.json" >/dev/null 2>"$OUT/osv-error.txt"; OSV=$?
  if (( OSV > 1 )) && grep -qsiE 'request failed|forbidden|no such host|timeout' "$OUT/osv-error.txt"; then
    rm -f "$OUT/dependencias.json"; FALLBACK=1
    linea "- ⚠️ OSV-Scanner no pudo consultar api.osv.dev (sin red). Respaldo:"
    for L in $(find "$DIR" -name package-lock.json -not -path '*/node_modules/*' 2>/dev/null); do
      (cd "$(dirname "$L")" && npm audit --package-lock-only --json 2>/dev/null) | python3 -I "$AQUI/npm_audit_resumen.py" >> "$RES"
    done
    for R in $(find "$DIR" -name requirements*.txt -not -path '*/node_modules/*' 2>/dev/null); do
      tiene pip-audit && pip-audit -r "$R" --progress-spinner off 2>/dev/null | tail -n +3 | head -12 | sed 's/^/- 🟠 /' >> "$RES"
    done
  fi
  [[ ${FALLBACK:-0} == 1 ]] || python3 -I - "$OUT/dependencias.json" >> "$RES" <<'PY'
import json,sys,os
p=sys.argv[1]
if not os.path.exists(p) or os.path.getsize(p)==0:
    print("- ⚪ Sin lockfiles reconocidos (package-lock.json, pnpm-lock.yaml, requirements.txt, uv.lock…)"); sys.exit()
d=json.load(open(p)); filas=[]; mal=0
for r in d.get("results",[]):
    for pk in r.get("packages",[]):
        pkg=pk["package"]; ids=[v["id"] for v in pk.get("vulnerabilities",[])]
        if any(i.startswith("MAL-") for i in ids): mal+=1
        sev=0.0
        for g in pk.get("groups",[]):
            try: sev=max(sev,float(g.get("max_severity") or 0))
            except ValueError: pass
        filas.append((sev,pkg["name"],pkg.get("version"),len(ids),any(i.startswith("MAL-") for i in ids)))
filas.sort(reverse=True)
if not filas: print("- ✅ Sin vulnerabilidades conocidas"); sys.exit()
for sev,n,v,c,m in filas[:12]:
    ic="🔴" if m or sev>=9 else "🟠" if sev>=7 else "🟡" if sev>=4 else "⚪"
    print(f"- {ic} {n}@{v}: {c} aviso(s), severidad máx {sev or 's/d'}{' · PAQUETE MALICIOSO' if m else ''}")
if len(filas)>12: print(f"- … y {len(filas)-12} paquetes más en dependencias.json")
PY
  C=$(grep -c '^- 🔴' <(sed -n '/## 3/,/## 4/p' "$RES")); A=$(grep -c '^- 🟠' <(sed -n '/## 3/,/## 4/p' "$RES"))
  CRIT=$((CRIT+C)); ALTO=$((ALTO+A))
else FALTAN+=("osv-scanner: go install github.com/google/osv-scanner/v2/cmd/osv-scanner@latest"); linea "- ⚠️ OSV-Scanner no instalado"; fi
linea ""

# 4. Código (reglas propias + reglas comunitarias en modo completo)
linea "## 4. Código (Opengrep/Semgrep con reglas propias)"
MOTOR=""; tiene opengrep && MOTOR=opengrep; [[ -z "$MOTOR" ]] && tiene semgrep && MOTOR=semgrep
if [[ -n "$MOTOR" ]]; then
  CFG=(--config "$REGLAS"); [[ $COMPLETO == 1 && $MOTOR == semgrep ]] && CFG+=(--config p/owasp-top-ten)
  export SEMGREP_ENABLE_VERSION_CHECK=0
  $MOTOR scan "${CFG[@]}" --json -o "$OUT/codigo.json" --exclude .seguridad --exclude node_modules --exclude dist --exclude build --metrics=off -q "$DIR" >/dev/null 2>&1 \
   || $MOTOR scan "${CFG[@]}" --json -o "$OUT/codigo.json" -q "$DIR" >/dev/null 2>&1
  python3 -I - "$OUT/codigo.json" "$DIR" >> "$RES" <<'PY'
import json,sys,os
p,base=sys.argv[1],sys.argv[2]
if not os.path.exists(p): print("- ⚠️ El análisis de código no generó reporte"); sys.exit()
r0=json.load(open(p)).get("results",[]); r=[]; vistos=set()
for x in r0:
    k=(x["check_id"],x["path"],x["start"]["line"])
    if k not in vistos: vistos.add(k); r.append(x)
mapa={"critico":"🔴","alto":"🟠","medio":"🟡"}
if not r: print("- ✅ Sin hallazgos con las reglas propias")
for x in r[:20]:
    niv=(x.get("extra",{}).get("metadata",{}) or {}).get("nivel") or {"ERROR":"alto","WARNING":"medio"}.get(x["extra"].get("severity"),"bajo")
    regla=x["check_id"].split(".")[-1]
    print(f"- {mapa.get(niv,'⚪')} {regla} en {os.path.relpath(x['path'],base)}:{x['start']['line']} · {x['extra']['message']}")
if len(r)>20: print(f"- … y {len(r)-20} más en codigo.json")
PY
  SEC=$(sed -n '/## 4/,/## 5/p' "$RES"); CRIT=$((CRIT+$(grep -c '^- 🔴' <<<"$SEC"))); ALTO=$((ALTO+$(grep -c '^- 🟠' <<<"$SEC"))); MEDIO=$((MEDIO+$(grep -c '^- 🟡' <<<"$SEC")))
else FALTAN+=("opengrep (binario de github.com/opengrep/opengrep/releases) o semgrep: pipx install semgrep"); linea "- ⚠️ Ni Opengrep ni Semgrep instalados"; fi
linea ""

# 5. Supabase / Firebase / bots (chequeos que las herramientas no hacen)
linea "## 5. Base de datos, webhooks y bots"
MIGS=$(find "$DIR" -path "*/node_modules" -prune -o \( -path "*supabase/migrations/*.sql" -o -name "*schema*.sql" \) -print 2>/dev/null)
if [[ -n "$MIGS" ]]; then
  python3 -I - $MIGS >> "$RES" <<'PY'
import re,sys
creadas=set(); rls=set(); abiertas=[]
for f in sys.argv[1:]:
    t=open(f,encoding="utf-8",errors="ignore").read().lower()
    for m in re.finditer(r"create\s+table\s+(?:if\s+not\s+exists\s+)?([\w\".]+)",t):
        n=m.group(1).replace('"','').split(".")[-1]; creadas.add(n)
    for m in re.finditer(r"alter\s+table\s+(?:only\s+)?([\w\".]+)\s+enable\s+row\s+level\s+security",t):
        rls.add(m.group(1).replace('"','').split(".")[-1])
    for m in re.finditer(r"create\s+policy[^;]*?using\s*\(\s*true\s*\)",t,re.S):
        abiertas.append(f)
sin=sorted(creadas-rls)
for n in sin: print(f"- 🔴 Tabla '{n}' creada sin 'enable row level security' en las migraciones")
if abiertas: print(f"- 🟠 {len(abiertas)} política(s) con using (true): revisar que no sean tablas con datos de clientes")
if not sin and not abiertas and creadas: print(f"- ✅ {len(creadas)} tablas con RLS en migraciones (confirmar también en el panel: Advisors)")
PY
else linea "- ⚪ Sin migraciones SQL en el repo: revisar RLS en el panel (Advisors) o con supabase-revision.sql"; fi
if grep -qsE 'verify_jwt\s*=\s*false' "$DIR/supabase/config.toml"; then hallazgo medio "Edge Function con verify_jwt=false: es pública; debe verificar firma (webhook) o token por su cuenta"; fi
for f in $(grep -rlsiE 'hub\.verify_token|hub\.challenge' "$DIR" --include=*.{js,ts,mjs,py} --exclude-dir={node_modules,dist,build,.seguridad} 2>/dev/null); do
  grep -qsiE 'x-hub-signature-256' "$f" || hallazgo critico "Webhook de WhatsApp sin verificar X-Hub-Signature-256: ${f#$DIR/} (plantillas/webhook-whatsapp.ts)"
done
SW=$(grep -rlsE "addEventListener\(['\"]fetch" "$DIR" --include=*.js --exclude-dir={node_modules,.seguridad} 2>/dev/null | head -3)
for f in $SW; do grep -qsE 'cache\.put|caches\.open' "$f" && ! grep -qsiE 'supabase|/rest/v1|/auth/|/api/' "$f" && hallazgo medio "Service worker ${f#$DIR/} cachea respuestas sin excluir la API: podría guardar datos personales"; done
linea ""

# 6. GitHub Actions
if [[ -d "$DIR/.github/workflows" ]]; then
  linea "## 6. GitHub Actions (zizmor)"
  if tiene zizmor; then
    zizmor --offline --format json "$DIR/.github/workflows" > "$OUT/actions.json" 2>/dev/null
    python3 -I - "$OUT/actions.json" "$DIR" >> "$RES" <<'PY'
import json,sys,os
try: r=json.load(open(sys.argv[1]))
except Exception: print("- ⚠️ zizmor no pudo leer los workflows"); sys.exit()
ic={"High":"🟠","Medium":"🟡","Low":"⚪","Informational":"⚪"}
if not r: print("- ✅ Sin hallazgos")
for x in r[:12]:
    loc=""
    if x.get("locations"):
        k=x["locations"][0]["symbolic"]["key"].get("Local",{}); loc=k.get("given_path") or k.get("verbatim_path") or ""
        loc=f'{os.path.basename(loc)}:{x["locations"][0]["concrete"]["location"]["start_point"]["row"]+1}'
    print(f"- {ic.get(x['determinations']['severity'],'⚪')} {x['ident']}: {x['desc']} ({loc})")
PY
    ALTO=$((ALTO+$(sed -n '/## 6/,$p' "$RES" | grep -c '^- 🟠')))
  else FALTAN+=("zizmor: pipx install zizmor"); linea "- ⚠️ zizmor no instalado"; fi
  linea ""
fi

# 7. Android, Docker y Excel con macros (puntos 17-19 de la skill)
EXTRA=$(find "$DIR" \( -path '*/node_modules' -o -path '*/.git' -o -path '*/build' \) -prune -o \( -name AndroidManifest.xml -o -name network_security_config.xml -o -name 'capacitor.config.*' -o -name Dockerfile -o -name '*.bas' -o -name '*.cls' \) -print 2>/dev/null)
if [[ -n "$EXTRA" ]]; then
  linea "## 7. Android, Docker y Excel"
  while IFS= read -r f; do
    r="${f#$DIR/}"
    case "$f" in
      *AndroidManifest.xml)
        [[ "$f" == */debug/* ]] && continue
        grep -qs 'android:debuggable="true"' "$f" && hallazgo alto "$r: android:debuggable=\"true\" (quitar en release)"
        grep -qs 'usesCleartextTraffic="true"' "$f" && hallazgo alto "$r: usesCleartextTraffic=\"true\" (permite HTTP sin cifrar)"
        grep -qs 'android:allowBackup="true"' "$f" && hallazgo medio "$r: allowBackup=\"true\" (copia de datos sin control; falso si guarda datos de clientes)";;
      *network_security_config.xml)
        grep -qs 'cleartextTrafficPermitted="true"' "$f" && hallazgo alto "$r: cleartextTrafficPermitted=\"true\""
        grep -qs 'src="user"' "$f" && hallazgo medio "$r: confía en certificados instalados por el usuario";;
      *capacitor.config.*)
        grep -qsE '^[^/]*url[\"\x27]?\s*:\s*[\"\x27]http' "$f" && hallazgo alto "$r: server.url apunta a un servidor (solo para desarrollo, quitar antes de publicar)";;
      *Dockerfile)
        grep -qsE '^\s*USER\s+' "$f" || hallazgo medio "$r: la imagen corre como root (falta USER)"
        grep -qsiE '^\s*(ENV|ARG)\s+\S*(KEY|SECRET|TOKEN|PASSWORD)' "$f" && hallazgo alto "$r: posible secreto en ENV/ARG (queda dentro de la imagen)";;
      *.bas|*.cls)
        grep -qsiE '(sb_secret_|service_role|password\s*=\s*"|apikey\s*=\s*"|Bearer\s+[A-Za-z0-9])' "$f" && hallazgo critico "$r: el VBA parece tener una clave o contraseña escrita (se lee en segundos)";;
    esac
  done <<< "$EXTRA"
  linea ""
fi

# Cabecera del resumen (conteo final desde el propio resumen)
CRIT=$(grep -c '^- 🔴' "$RES"); ALTO=$(grep -c '^- 🟠' "$RES"); MEDIO=$(grep -c '^- 🟡' "$RES")
VEREDICTO="✅ Sin críticos ni altos: se puede publicar tras revisar los puntos con criterio (paso 3 de la skill)."
(( ALTO>0 )) && VEREDICTO="🟠 Hay $ALTO alto(s): arreglar antes de publicar."
(( CRIT>0 )) && VEREDICTO="🔴 Hay $CRIT crítico(s): no publicar hasta arreglarlos."
{ echo "**$VEREDICTO**  (críticos $CRIT · altos $ALTO · medios $MEDIO)"; echo; cat "$RES"; } > "$RES.tmp" && mv "$RES.tmp" "$RES"
if (( ${#FALTAN[@]} )); then { echo; echo "## Falta instalar (para revisar mejor)"; printf -- '- %s\n' "${FALTAN[@]}"; } >> "$RES"; fi
[[ -f "$DIR/.seguridad/aceptados.md" ]] && echo -e "\n_Hay riesgos aceptados en .seguridad/aceptados.md: no repetirlos._" >> "$RES"
rm -f "$OUT/_n_secretos.txt" "$OUT/osv-error.txt"
echo "Listo: $RES"
(( CRIT>0 )) && exit 2; (( ALTO>0 )) && exit 1; exit 0
