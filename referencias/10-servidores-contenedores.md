# 10 · Servidores, VM y contenedores (Oracle, Docker)

Para: lector-datos en Oracle Always Free, cualquier API propia, imágenes Docker (albrisa tiene Dockerfile).

## Servidor o VM
1. **Sin puertos abiertos** si se puede: Cloudflare Tunnel (`cloudflared`) sale hacia Cloudflare; la VM no recibe conexiones de internet. En Oracle: Security List y firewall del sistema solo con 22 desde su IP (o cerrado si usa la consola de Oracle o Tunnel).
2. **SSH:** solo con llave (`PasswordAuthentication no`, `PermitRootLogin no`), llave con frase, guardada fuera del repo.
3. **Usuario sin root** para la app; servicio con `systemd` y `NoNewPrivileges=yes`, `ProtectSystem=strict`.
4. **Actualizaciones automáticas** de seguridad (`unattended-upgrades` en Ubuntu, `dnf-automatic` en Oracle Linux).
5. **Secretos** en variables del servicio o archivo con permiso 600, nunca en la imagen ni en el repo. Rotar si la VM se reinstala.
6. **Límite de peticiones y tamaño** en la API (ya en lector-datos: 30/min por IP, tope de archivo) y clave propia (`LECTOR_API_KEY`).
7. **Respaldo** de la configuración (no de datos de clientes en el repo) y prueba de reinstalar desde cero una vez.
8. **Alertas:** correo de Oracle por uso y apagado de instancias inactivas (Always Free reclama VMs ociosas: dejar un uso mínimo).

## Docker
1. Imagen base mínima y fijada por digest (`python:3.13-slim@sha256:...`).
2. `USER` sin root; sin `--privileged`; solo los puertos necesarios.
3. Nada secreto en `COPY` ni `ENV`; `.dockerignore` con `.env`, `.git`, respaldos.
4. Revisar: `hadolint Dockerfile` (lo hace el hook de calidad) y `osv-scanner scan image <imagen>` o `grype <imagen>` antes de publicar.
5. Reconstruir la imagen al menos una vez al mes para traer parches.
