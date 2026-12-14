"""Resume la salida JSON de `npm audit --json` en líneas para resumen.md."""
import json, sys
ORDEN = ["critical", "high", "moderate", "low", "info"]
IC = {"critical": "🔴", "high": "🟠", "moderate": "🟡", "low": "⚪", "info": "⚪"}
try:
    d = json.load(sys.stdin)
except Exception:
    print("- ⚠️ npm audit no respondió"); sys.exit()
v = d.get("vulnerabilities", {})
if not v:
    print("- ✅ npm audit: sin vulnerabilidades conocidas")
for nombre, x in sorted(v.items(), key=lambda kv: ORDEN.index(kv[1].get("severity", "info")))[:12]:
    sev = x.get("severity", "info")
    arreglo = "sí" if x.get("fixAvailable") else "no"
    print(f"- {IC[sev]} {nombre} ({x.get('range','')}): {sev} · tiene arreglo: {arreglo}")
if len(v) > 12:
    print(f"- … y {len(v)-12} más (npm audit)")
