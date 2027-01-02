# 0015 — ClearML privado en red privada, sin exposición pública

## Estado

Aceptada el 2027-01-02. No autoriza cambios en Cloudflare, DNS, Kubernetes,
clúster K3s ni ClearML: sólo prepara el código y la documentación del repositorio
`infra`. No cambia el scheduler único (ADR-0012) ni la identidad de nodos
(ADR-0013).

## Contexto

ADR-0010 y ADR-0011 planificaron ClearML detrás de Cloudflare con hostnames
públicos (`clearml-app/api/files.<dominio>`), dos túneles (`cl-prod-ventero` y
`cl-prod-clearml`) y Access. La publicación quedó bloqueada: ClearML OSS no
aísla credenciales por cola ni por artefacto (ADR-0012), y `clearml-agent`
4.0.19 ni Maritornes pueden inyectar cabeceras `CF-Access-Client-Id`/`Secret`
ni autenticar el flujo interactivo de Access. Cloudflare WARP con rutas
privadas por hostname (`warp_routing`) no existe en el schema del provider
`cloudflare/cloudflare ~> 5.30.0`, y exigiría enrollar dispositivos y ampliar
permisos. Mientras tanto el despliegue de `main` usaba NodePort LAN
(30035/30036/30037), una superficie innecesaria para una misión que no expone
ClearML a Internet.

## Decisión

- **ClearML completamente privado**: sin hostnames públicos, sin DNS, sin
  aplicaciones Access, sin reglas WAF/rate limit y sin túnel Cloudflare.
  `cl-prod-clearml`, el conector `cloudflared-clearml` y los manifiestos
  `kubernetes/clearml/cloudflared/` se retiran del repositorio.
- **Sólo Ventero se publica** por el túnel único `cl-prod-ventero` (hostnames
  `ventero.`, `discord.`, `enroll.`, `nodes.<dominio>`), con las reglas de
  Access existentes.
- **Services ClearML `ClusterIP`** (`clearml-webserver:8080` → pod 80,
  `clearml-apiserver:8008`, `clearml-fileserver:8081`). Sin NodePort ni
  LoadBalancer; `services.nodeports: "0"` y `services.loadbalancers: "0"` en
  la cuota. `clientConfigurationApiUrl/FilesUrl` apuntan a los nombres
  internos del clúster.
- **Ventero → ClearML en clúster** por `clearml-apiserver.clearml.svc.cluster.local:8008`;
  NetworkPolicy `clearml-allow-ventero-apiserver` permite sólo namespace
  `ventero` → pod `clearml-apiserver` TCP 8008. El chart de Ventero (fuera de
  `infra`) debe corregir su `CLEARML_API_HOST` y su egress de `:8000` a
  `:8008`.
- **Vía privada de operadores y agentes remotos**: red privada autorizada. En
  un nodo K3s con kubeconfig autorizado, `kubectl -n clearml port-forward
  --address 127.0.0.1 svc/clearml-{apiserver,webserver,fileserver}
  {8008,8080,8081}:{8008,8080,8081}` y publicación mediante el mecanismo de
  acceso privado autorizado (HTTPS con ACL restrictivas; no ejecutado).
  **Maritornes no usa Ventero como proxy**: `clearml.conf` apunta directamente
  a las URLs privadas autorizadas con credenciales ClearML propias. Los agentes
  remotos necesitan acceso aprobado a la red privada o un mecanismo privado
  alternativo aprobado.
- **NetworkPolicies ClearML**: default-deny Ingress+Egress, DNS, intra-namespace,
  probes `${NODE_IP}/32`, allowlist `${PRIVATE_NETWORK_CIDR}` y
  `${OPERATOR_NETWORK_CIDR}` a 80/8008/8081 y la regla
  Ventero→apiserver :8008. Sin egress amplio a Internet; DBs fuera del
  namespace siguen inalcanzables. Se elimina `TUNNEL_NS` de parámetros y
  render.

## Alternativas

- **Hostnames públicos + Cloudflare Access**: rechazada; OSS sin aislamiento
  por identidad/artefacto y clientes sin cabeceras de Access.
- **Access Service Token para agentes**: rechazada; `clearml-agent` 4.0.19 y
  Maritornes no pueden añadir `CF-Access-Client-Id/Secret` sin cambios no
  autorizados.
- **Cloudflare WARP + rutas privadas por hostname**: rechazada en esta fase;
  `warp_routing` ausente en provider v5.30, requiere enrollar dispositivos y
  permisos adicionales; tampoco resuelve aislamiento OSS.
- **NodePort LAN**: rechazada; expone ClearML en la LAN personal sin defensa
  de identidad de red y contradice la misión de privacidad.

## Consecuencias

- Desaparecen hostnames, DNS, Access, túnel y conector ClearML; sólo queda
  `cl-prod-ventero`. Los manifiestos obsoletos se eliminan.
- Operadores y agentes autorizados necesitan acceso a la red privada y ACL
  adecuada; el acceso privado depende del mecanismo privado y del `port-forward`
  local.
- No hay alcanzabilidad pública de ClearML; la superficie se reduce a
  ClusterIP + red privada autorizada.
- El chart de Ventero queda desalineado en puerto (`:8000` vs `:8008`) hasta su
  corrección en `eduardez/Ventero`.
- No se ha ejecutado ni verificado nada en vivo: ni cluster, ni mecanismo de
  acceso privado, ni Terraform/Cloudflare. Backups y restore de ClearML no cambian.

## Implicaciones operativas

- Aplicar los manifiestos ClearML actualizados (ClusterIP, cuota, NP) sólo con
  autorización; verificar `kubectl -n clearml get svc` sin `nodePort` y
  `kubectl get netpol -n clearml` con default-deny y allowlist.
- Para operar la UI/API/Files desde fuera del clúster: levantar el
  `port-forward` atado a `127.0.0.1` y usar el mecanismo de acceso privado
  autorizado; nunca `--address 0.0.0.0`, NodePort ni túnel Cloudflare. Para
  agentes, configurar `clearml.conf` con las URLs privadas autorizadas y
  credenciales propias.
- Al publicar Ventero, mantener `enable_ventero_endpoints=false` y
  `enable_public_access=false` hasta revisión; no existe variable pública de
  ClearML.
- No imprimir tokens, `clearml.conf` ni contenido de Secret en logs.

## Condiciones de revisión

Revisar esta decisión si ClearML incorpora aislamiento de credenciales por
identidad/artefacto y autenticación compatible con Access; si el provider
Cloudflare y la organización autorizan WARP con rutas privadas; si se aprueba
otro mecanismo de ingreso privado (VPN, proxy autenticado) con ACL verificadas;
o si cambia la política de privacidad de la misión.
