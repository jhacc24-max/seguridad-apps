#!/usr/bin/env bash
# Copiar a .git/hooks/pre-commit y dar permiso: chmod +x .git/hooks/pre-commit
# Bloquea el commit si lo que se va a subir trae claves o un .env.
set -e
if git diff --cached --name-only | grep -E '(^|/)\.env($|\.)' | grep -vq '\.example$'; then
  echo "⛔ Estás por subir un archivo .env. Quítalo con: git restore --staged <archivo>"; exit 1
fi
if command -v betterleaks >/dev/null; then
  git diff --cached | betterleaks stdin --redact --no-banner -l error || { echo "⛔ Posible clave en el commit. Revisa arriba (valores ocultos)."; exit 1; }
else
  echo "Aviso: instala betterleaks para revisar claves antes de cada commit."
fi
