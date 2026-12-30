# Red y exposición

Solo 3 NodePorts en ${NODE_NAME} (`${NODE_IP}`), ninguno de DBs:
| NodePort | svc | puerto pod | uso |
|---|---|---|---|
| 30035 | clearml-webserver | 8080 | UI web (+ proxy `/api`) |
| 30036 | clearml-apiserver | 8008 | API SDK/agentes |
| 30037 | clearml-fileserver | 8081 | artefactos (token bearer de apiserver) |

Acceso: LAN `${NODE_IP}` o tailnet `$(tailnet IP de NODE_NAME)` (${NODE_NAME}, donde corren los pods).
**<master-node> NO sirve estos NodePorts** (30035/36/37 → connection refused; otros NodePorts como 30033/30112 sí). Anomalía de master, ajena a ClearML; usar IP de slave-0.

`30081` (default chart para fileserver) no se usa: ocupado por `<otro-servicio>`.
Mongo 27017, ES 9200, Dragonfly 6379: **solo ClusterIP**, nunca NodePort.

## NetworkPolicies (`networkpolicy.yml`)
| política | efecto |
|---|---|
| clearml-default-deny | default-deny Ingress + Egress en ns clearml |
| clearml-allow-dns | egress UDP/TCP 53 a kube-system (kube-dns pods) |
| clearml-allow-intra-namespace | todo tráfico dentro de ns clearml (app↔mongo/ES/redis) |
| clearml-allow-node-probes | ingress desde `${NODE_IP}/32` (kubelet tcpSocket probes) |
| clearml-allow-app-ingress | ingress TCP 80/8008/8081 a pods `app.kubernetes.io/name: clearml` desde `${LAN_CIDR}`, tailnet `${TAILNET_CIDR}` (cambio 2026-12-30) + ns `dev` (cloudflared) |

Prueba negativa hecha: pod en ns `default` no alcanza mongo/ES/apiserver (HTTP 000).
Resultado: Mongo/ES/Dragonfly aislados a intra-ns; artefactos del fileserver exigen bearer token; API exige auth.

## Cloudflare Tunnel
No se toca. Cuando operador decida publicar dominio, añadir ingress rule en la config del túnel
(Secret ns `dev`) apuntando a `clearml-webserver.clearml.svc:8080` y actualizar
`clientConfigurationApiUrl/FilesUrl` en `values.yaml` + `fileserver` host. Antes de exponer públicamente:
validar auth (ya activa: `/api/users.get_current_user` sin credenciales → 401).
