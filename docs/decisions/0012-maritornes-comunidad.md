# 0012 — Maritornes para cómputo comunitario (ADR-001)

## Estado

Aceptada, 2026-12-31. Ordena la ruta crítica PR00–PR07 del proyecto `Maritornes`
(agente Rust) y `ventero` (cervantes-compute).

## Contexto

ClearML OSS 2.0 (namespace `clearml`, chart 7.15.0) se opera como tracking y
ejecutor del piloto interno vía `ClearML Agent` en un host personal. No sirve
como ejecutor comunitario:

1. **Polling autónomo**: el `clearml-agent` sondea la cola y arranca trabajo
   por sí mismo. No hay forma de que el servidor emita una oferta de un solo uso
   con caducidad y ventana de confirmación antes de que el contenedor exista.
2. **RBAC Enterprise**: la gestión por usuario/proyecto/cola con permisos
   separados (credenciales por nodo con alcance acotado) es un privilegio
   Enterprise del servidor; en OSS todos los agentes comparten credenciales
   del servidor, así que un nodo podría leer o modificar tareas ajenas.

## Decisión

- **Maritornes ejecuta** (agente Rust en el nodo del contribuidor: Podman
  rootless + CDI por UUID de GPU, estado local SQLite, spool acotado).
- **Ventero asigna** (admisión, reservas, oferta de intento con `generation` y
  `lease`, revocación de credenciales, reconciliación).
- **ClearML solo tracking** (exportación de métricas/artefactos por la API REST
  existente desde Ventero; nunca ejecuta trabajo comunitario ni otorga
  credenciales a nodos).

Detalle de la especificación (diseño v1): ciclo completo de entrenamiento —
desconexión forzada, recuperación, publicación de métricas y liberación de GPU.

## Reversión

Solo si una prueba independiente demuestra que ClearML puede restringir por
intento (oferta de un solo uso, sin sondeo autónomo), por cola (credencial
acotada a una cola concreta) y por artefactos (acceso por tarea sin exponer
otras) en OSS. Hasta esa prueba, el `clearml-agent` comunitario queda
descartado.

## mTLS de nodos: cabeceras verificadas y contingencia

Validado en la documentación pública de Cloudflare
(`ssl/client-certificates/forward-a-client-certificate/`,
`ssl/client-certificates/byo-ca/`, `ruleset-engine` fields
`cf.tls_client_auth.*`). Fecha de verificación: 2026-12-31.

### Camino primario — Cloudflare mTLS

Cloudflare expone en Ruleset Engine el resultado de la validación del
certificado cliente (`cf.tls_client_auth.cert_verified`,
`cf.tls_client_auth.cert_revoked`, `cf.tls_client_auth.cert_rfc9440`,
`cf.tls_client_auth.cert_chain_rfc9440`). Las transformaciones de cabecera
*Remove* + *Set dynamic* (en ese orden, las *Remove* sin condición) construyen:

- `Client-Cert` (RFC 9440) solo si
  `cf.tls_client_auth.cert_verified and not cf.tls_client_auth.cert_revoked
  and not cf.tls_client_auth.cert_rfc9440_too_large`.
- `Client-Cert-Chain` solo si además la cadena no está vacía y no excede
  16 KiB.

Cabeceras de forwarding *legacy* (cuenta con Cloudflare Access,
`client_certificate_forwarding=true` por hostname): `Cf-Client-Cert-Der-Base64`
y `Cf-Client-Cert-Sha256`, enviadas solo en la primera petición de la conexión
mTLS; no fiables para validación por petición.

**Regla de Ventero**: el origin que sirve `nodes.<dominio>` **no** confía por sí
solo en esas cabeceras. Además de exigir `Client-Cert`:

1. La cabecera solo llega desde el conector `cloudflared` (regla *Remove*
   incondicional de `Client-Cert` y `Client-Cert-Chain` en el edge y en el
   origin si hubiera ingress intermedio).
2. Ventero deriva la huella SHA-256 del DER recibido y la contrasta con
   `node_credentials.cert_fingerprint` (no revocada, no expirada). Una cabecera
   forjada solo sirve si el cliente pudo presentar un certificado válido.
3. Revocación en Ventero (`node_credentials.revoked_at`) no depende de
   Cloudflare: se evalúa en cada petición.

### Restricción detectada

Subir una CA propia a Cloudflare (BYOCA) requiere cuenta **Enterprise** (máximo
5 CA). La CA gestionada por Cloudflare se emite por API y no autentica contra la
CA interna de Ventero.

### Contingencia activada

Si la cuenta de CervantesLabs no es Enterprise (BYOCA no disponible), se
termina mTLS en el propio origin: ingress nginx dedicado en ADAM con
`ssl_client_certificate /etc/nginx/node-ca/ca.crt`
(`ssl_verify_client on`, TLS extremo a extremo) y el mismo middleware de Ventero
(`requireNodeCert`: huella + revocación). El contrato de aplicación no cambia:
misma cabecera `Client-Cert`, misma tabla `node_credentials`, mismo runbook.

## Consecuencias

- Manifiestos (Helm chart `cervantes-compute`, Ingress/Route del host `nodes.`,
  reglas WAF/transform y ingress nginx de contingencia) se entregan como
  artefactos del repositorio; **no se aplican** sin autorización expresa.
- El piloto legado de ClearML en Israfel (`provision-gpu-worker.sh`) permanece
  intacto para pruebas internas de lectura; nunca ambos modos a la vez sobre el
  mismo dispositivo.
- PR08 (Discord) y PR09 (piloto de 2 contribuidores) quedan fuera de esta
  ruta; el lanzamiento es administrativo desde Ventero y etiquetado como prueba.
