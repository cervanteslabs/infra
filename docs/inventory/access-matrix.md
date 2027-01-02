# Matriz de acceso real

Última verificación: 2026-12-31 (documento); edición privada ClearML:
2027-01-02. Solo datos del repositorio; sin secretos.
La verificación en vivo (`kubectl get svc,netpol -n clearml`) **quedó pendiente**:
en la máquina de trabajo no hay `kubectl` ni kubeconfig autorizado
(`~/.kube` no existe). Comandos para ejecutarla desde una sesión con acceso:

```bash
kubectl get svc,netpol -n clearml -o wide
kubectl get ns clearml -o jsonpath='{.metadata.labels}'
kubectl -n clearml get svc -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.spec.type}{"\t"}{.spec.ports[*].nodePort}{"\n"}{end}'
```

## Identidades

| Identidad | Cómo se autentica | Alcance actual |
|---|---|---|
| Bot Discord (solo lectura operativa en Ventero) | sesión OAuth2 Discord; MFA en operaciones privilegiadas | UI/API Ventero; nunca ClearML directo |
| Investigador (miembro CervantesLabs) | Cuenta y rol en Discord; sin acceso al dashboard Ventero | Lanza runs solo por Discord; Ventero valida y publica internamente |
| Admin Ventero | Discord OAuth2 + capacidad admin + MFA | Ventero: admisión, aprobación, dispatch, revocación de nodos |
| Nodo contribuidor (Maritornes) | firma RFC 9421 ECDSA P-256 (`nodes.<dominio>`) + `keyid` (huella SPKI SHA-256) en `node_credentials`; TLS de servidor validado | `/api/v1/node/*` (heartbeat, inventario, reconciliación, `rotate-key`); sin claim/lease ni `/attempts/*` |
| `cloudflared-ventero` (pod K8s) | token de túnel en Secret K8s | Solo `cervantes-compute.ventero.svc.cluster.local:3000` (namespace `ventero`) |
| Access Service Token | `CF-Access-Client-Id`/`Secret` | Hostnames Ventero con política `non_identity`; desactivados por defecto. No se usa para ClearML |
| Operador/agente autorizado en red privada | identidad de dispositivo/nodo en la red privada + ACL | ClearML privado vía `port-forward --address 127.0.0.1` + acceso privado autorizado (previsto, no ejecutado) o intra-clúster |
| Agente ClearML supervisado por Maritornes | claves ClearML (`clearml.conf` 0600 del nodo) | Consume la cola aprobada en ClearML usando endpoint privado autorizado; en OSS comparte credenciales, aislamiento pendiente (ADR-0012) |
| Agente ClearML piloto legado | claves personales ClearML (`provision-gpu-worker.sh`, legado) | Cola propia en ClearML; no coexistir con el agente supervisado en la misma GPU |

## Recursos y quién alcanza qué

| Recurso | Usuarios | Nodos Maritornes | Admin | Notas |
|---|---|---|---|---|
| ClearML Web (`clearml-webserver.clearml.svc:8080`) | **no** | **no** | sí, vía red privada autorizada | Sin hostname público ni Access; ClusterIP |
| ClearML API (`clearml-apiserver.clearml.svc:8008`) | **no** | nodo con agente ClearML (vía red privada, no desde código de la PR) | sí, vía red privada | Ventero en clúster usa `:8008` (chart Ventero pendiente de corregir `:8000`); aislamiento OSS pendiente |
| ClearML Files (`clearml-fileserver.clearml.svc:8081`) | **no** | **no** | sí, vía red privada | Artefactos v1 en PVC/NFS del clúster; sin túnel |
| PostgreSQL/ES/Mongo/Dragonfly de ClearML | **no** | **no** | **no** | NetworkPolicy default-deny; solo intra-namespace |
| Ventero Web/API (`ventero.<dominio>`) | sí (sesión) | **no** (rechazado: sin cookie/capability) | sí | Fail-closed sin sesión → 401; `app.<dominio>` ya no es el host por defecto |
| Ventero API de nodos (`nodes.<dominio>/api/v1/node/*`) | **no** | sí, con firma RFC 9421 válida, `keyid` registrado y no revocado | no (no aplica) | RFC 9421 + `Content-Digest` + nonce de un solo uso + revocación propia |
| Ventero API de intentos (`nodes.<dominio>/api/v1/attempts/<id>/*`) | **no** | **retirada** (sin claim/lease; tablas históricas solo auditoría) | no | El contrato vigente solo expone identidad, inventario y reconciliación en `/api/v1/node/*` |
| Túnel Cloudflare / conector Ventero | **no** | **no** | sí (operación) | Un único túnel `cl-prod-ventero`; egress allowlist DNS, Cloudflare 7844 y `ventero:3000` |
| K3s API | **no** | **no** | sí (kubeconfig) | Sin acceso público; cloudflared sin API K8s |

## Superficie expuesta verificada en repositorio

- `kubernetes/clearml/values.yaml`: tres Services `ClusterIP` (web 8080, api
  8008, files 8081); sin NodePort. URLs internas `clearml-apiserver:8008` y
  `clearml-fileserver:8081`.
- `kubernetes/clearml/quota.yml`: `services.nodeports: "0"` y
  `services.loadbalancers: "0"`.
- `kubernetes/clearml/networkpolicy.yml`: default-deny ingress+egress, DNS a
  kube-dns, intra-namespace, probes desde `NODE_IP`, allowlist red privada y
  red autorizada
  a puertos de contenedor 80/8008/8081, y namespace `ventero` sólo al pod
  `clearml-apiserver` TCP 8008.
- `kubernetes/cervantes-ingress/30-connector-ventero.yaml`: egress acotado a
  198.41.192.0/24 y 198.41.200.0/24 (UDP/TCP 7844) y a `ventero` :3000.
  `40-connector-clearml.yaml` y `kubernetes/clearml/cloudflared/` retirados.
- `terraform/environments/prod/variables.tf`: `enable_ventero_endpoints=false`
  y `enable_public_access=false` por defecto; sin reglas SSH/TCP/RDP; sin
  recursos ClearML.

## Pendiente de verificación en vivo

- Confirmar que no existe Ingress/Route adicional en `clearml` ni en `default`.
- Confirmar que los Services ClearML no tienen `nodePort` ni LoadBalancer.
- Confirmar la lista real de pods/servicios del conector y su NetworkPolicy
  aplicada (`kubectl get netpol -n clearml -o yaml`).
- Probar la ruta de red privada (`port-forward` + acceso privado autorizado) y
  sus ACL; no ejecutada en esta fase.
