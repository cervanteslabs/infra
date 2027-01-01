# Matriz de acceso real

Última verificación: 2026-12-31. Solo datos del repositorio; sin secretos.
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
| Investigador (miembro CervantesLabs) | Discord OAuth2 | Ventero: ver sus jobs, sin `LAUNCH_ADMIN` |
| Admin Ventero | Discord OAuth2 + capacidad admin + MFA | Ventero: admisión, aprobación, dispatch, revocación de nodos |
| Nodo contribuidor (Maritornes) | cert cliente mTLS (`nodes.<dominio>`) + huella en `node_credentials` | `/api/v1/node/*` (heartbeat, inventario, reconciliación, renovación); sin claim/lease ni `/attempts/*` |
| `cloudflared` (pod K8s) | token de túnel en Secret K8s | Solo ClusterIP de `clearml-webserver:8080`, `clearml-apiserver:8008`, `clearml-fileserver:8081` |
| Access Service Token | `CF-Access-Client-Id`/`Secret` | Hostnames con política `non_identity`; desactivados por defecto |
| Agente ClearML supervisado por Maritornes | claves ClearML (`clearml.conf` 0600 del nodo) | Consume la cola aprobada en ClearML; en OSS comparte credenciales, riesgo de RBAC abierto (ADR-0012) |
| Agente ClearML piloto legado (Israfel) | claves personales ClearML (`provision-gpu-worker.sh`, legado) | Cola propia en ClearML; no coexistir con el agente supervisado en la misma GPU |

## Recursos y quién alcanza qué

| Recurso | Bot/Usuarios | Nodos Maritornes | Admin | Notas |
|---|---|---|---|---|
| ClearML Web (`clearml-app.<dominio>` :30035) | sí, con Access | **no** | sí | UI solo tras túnel; NodePort temporal en LAN |
| ClearML API (`clearml-api.<dominio>` :30036) | sí, con Access | nodo con agente ClearML (no desde código de la PR) | sí | Ventero crea/encola tareas y consulta estado; el agente consume la cola. OSS sin RBAC por cola: aislamiento pendiente |
| ClearML Files (`clearml-files.<dominio>` :30037) | sí, con Access | **no** | sí | Artefactos v1 residen en PVC de ADAM |
| PostgreSQL/ES/Mongo/Dragonfly de ClearML | **no** | **no** | **no** | NetworkPolicy default-deny; solo intra-namespace |
| Ventero Web/API (`app.<dominio>`) | sí (sesión) | **no** (rechazado: sin cookie/capability) | sí | Fail-closed sin sesión → 401 |
| Ventero API de nodos (`nodes.<dominio>/api/v1/node/*`) | **no** | sí, con cert válido y no revocado | no (no aplica) | mTLS + huella + revocación propia |
| Ventero API de intentos (`nodes.<dominio>/api/v1/attempts/<id>/*`) | **no** | **retirada** (sin claim/lease; tablas históricas solo auditoría) | no | El contrato vigente solo expone identidad, inventario y reconciliación en `/api/v1/node/*` |
| Túnel Cloudflare / conector | **no** | **no** | sí (operación) | Egress allowlist a netblocks de Cloudflare y puertos de pods |
| K3s API | **no** | **no** | sí (kubeconfig) | Sin acceso público; cloudflared sin API K8s |

## Superficie expuesta verificada en repositorio

- `kubernetes/clearml/values.yaml`: tres NodePort en LAN (`30035/30036/30037`),
  pensados como temporales hasta migrar a túnel (`kubernetes/clearml/docs/network.md`).
- `kubernetes/clearml/networkpolicy.yml`: default-deny ingress+egress, DNS a
  kube-dns, intra-namespace, probes desde `NODE_IP`, allowlist LAN y `TUNNEL_NS`
  solo a los puertos de contenedor 80/8008/8081.
- `cloudflared/40-networkpolicy-connector.yaml`: egress acotado a
  198.41.192.0/24 y 198.41.200.0/24 (UDP/TCP 7844) y a los tres pods.
- `terraform/environments/prod/variables.tf`: `enable_public_hostnames = false`
  por defecto; sin reglas SSH/TCP/RDP.

## Pendiente de verificación en vivo

- Confirmar que no existe Ingress/Route adicional en `clearml` ni en `default`.
- Confirmar que las NodePort LAN solo escuchan en interfaces internas
  (firewall del host) — no verificable desde este repo.
- Confirmar la lista real de pods/servicios del conector y su NetworkPolicy
  aplicada (`kubectl get netpol -n clearml -o yaml`).
