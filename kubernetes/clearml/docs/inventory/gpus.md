# Inventario de máquinas GPU (entrenamiento externo)

Dato **no disponible todavía** en esta sesión: no hay inventario previo en el repo
(`docs/inventory.md` de cluster no lista GPUs) ni respuesta del operador. No se inventan valores.
Rellenar antes de registrar el primer entrenamiento productivo.

| modelo | VRAM | usuario Discord | cantidad | activo | última verificación |
|---|---|---|---|---|---|
| pendiente operador | | | | | |

Notas
- El cluster K3s **no entrena**: solo orquesta experimentos. Las máquinas GPU ejecutan ClearML
  Agent/SDK apuntando a `http://${NODE_IP}:30036` (api), `:30035` (web), `:30037` (files).
- `clearml.conf` de cada agente: `api { api_server, web_server, files_server, credentials { access_key: <user>, secret_key: <pw> } }`.
- Para ficheros grandes, preferir `default_output_uri` a S3 (S3 externo en <LAN_S3_HOST>:<PORT> ya existe; no
  configurado aquí) en vez del fileserver NFS.
- Cada entrada se actualiza al verificar la máquina (última verificación = fecha de prueba).
