# Runbook — mTLS para nodos Maritornes (`nodes.<dominio>`)

Estado: **no aplicado**. Este runbook describe la configuración prevista; los
manifiestos viven en `ventero/deploy/helm/cervantes-compute/templates/nodes-ingress.yaml`.
Nada se aplica a ADAM ni a Cloudflare sin autorización expresa del responsable.

## Arquitectura

- Host dedicado `nodes.<dominio>` solo para `/api/v1/enroll/**` y
  `/api/v1/node/**`. El contrato vigente no tiene claim/lease ni
  `/api/v1/attempts/**`; el panel web sigue en su host actual.
- Cloudflare termina mTLS usando la CA interna de nodos y exige certificado
  verificado; pasa a Ventero la cabecera RFC 9440 `Client-Cert` (y
  `Cf-Client-Cert-Sha256` como respaldo).
- Ventero **no confía** en cabeceras de identidad. Calcula la huella SHA-256 del
  DER del certificado, busca `node_credentials.cert_fingerprint` y comprueba
  `revoked_at IS NULL` y `expires_at > now()` en cada petición
  (`src/lib/server/nodes/auth.ts`). Revocar en Ventero basta: 401/403 inmediato.

## Requisitos previos (pendientes de verificación en Cloudflare)

1. CA interna: generar par una vez y guardar como Secret K8s
   `cervantes-compute-node-ca` con claves `ca.key` y `ca.crt` (ver
   `docs/inventory/credential-map.md`). La clave privada nunca sale del cluster.
2. Subir `ca.crt` a Cloudflare (API Shield → Client Certificates → CA), modo
   "mTLS with client certificates", enforcement en el host `nodes.<dominio>`.
3. Regla WAF en `nodes.<dominio>`: exigir `cf.tls_client_auth.cert_verified` eq
   `true` para todo el tráfico (excepto `/api/v1/enroll/` si se decide abrir
   bootstrap sin cert; alternativa: client cert opcional + código de un solo uso
   de 10 min y rate limit 5/min por IP, ya implementado en Ventero).
4. Cabeceras verificadas contra RFC 9440 / docs Cloudflare (ADR-001): Cloudflare
   envía `Client-Cert` (DER en base64 entre `:`) y `Cf-Client-Cert-Sha256`.
   Si la instancia no las entrega, aplicar contingencia del ADR: ingress nginx
   propio con `ssl_verify_client on` + `proxy_set_header X-Client-Cert-Der $ssl_client_escaped_cert`.

## Despliegue (cuando se autorice)

```bash
# 1) Secret con la CA (desde el gestor de secretos, nunca en git)
kubectl -n clearml create secret generic cervantes-compute-node-ca \
  --from-file=ca.key=/ruta/segura/ca.key --from-file=ca.crt=/ruta/segura/ca.crt

# 2) Variables en el Deployment (extensión pendiente en templates/deployment.yaml):
#    MARITORNES_CA_KEY    <- secretKeyRef cervantes-compute-node-ca/ca.key
#    MARITORNES_CA_CERT   <- secretKeyRef cervantes-compute-node-ca/ca.crt

# 3) Renderizar (sin aplicar) y revisar
helm template cervantes-compute ventero/deploy/helm/cervantes-compute \
  --set nodes.host=nodes.cervanteslabs.org > /tmp/ventero-rendered.yaml
# 4) Aplicación — SOLO con autorización expresa del responsable
# helm upgrade cervantes-compute ventero/deploy/helm/cervantes-compute -f values.prod.yaml
```

## Verificación

```bash
# Enrolamiento: el nodo llama a enroll/start, admin aprueba en la UI (/enroll),
# el nodo envía el CSR a enroll/csr y guarda cert+CA en ~/.local/state/maritornes/identity/.
# Heartbeat correcto:
curl --cert node.crt --key key.pem --cacert ca.crt \
  https://nodes.cervanteslabs.org/api/v1/node/heartbeat -d '{"local_state":"AVAILABLE"}'
# Revocación inmediata:
psql "$DATABASE_URL" -c "UPDATE node_credentials SET revoked_at=now() WHERE cert_fingerprint='<fp>';"
curl --cert node.crt --key key.pem ...   # -> 403 node certificate revoked
# Huella desconocida / sin cert -> 401; cert de otro nodo -> 403 (y sin acceso a filas ajenas).
# La identidad/inventario es local al nodo; no concede trabajo ni tareas ClearML.
```

## Prueba de suplantación

- Enviar `X-Discord-User-ID`, `X-Node-Id` o `X-Client-Cert-Der` falsos sin un
  certificado válido: Ventero debe responder 401/403 (solo se aceptan cabeceras
  de certificado puestas por el proxy de confianza; la identidad del nodo sale
  siempre de la huella). Tests en `ventero/tests/node-auth.test.ts`.
- Un nodo con certificado válido no puede leer ni modificar filas de otro nodo:
  todas las consultas de `/api/v1/node/**` filtran por `worker.id` derivado de
  la huella.
