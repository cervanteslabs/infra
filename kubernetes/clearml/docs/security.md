# Seguridad

## Controles activos
- **Auth ClearML**: activa. `auth.fixed_users` con usuario admin (password aleatorio 24B, en
  `values-secret.yaml` → ConfigMap `clearml-apiserver-conf`, y `.admin-credentials` 600 gitignored).
  `/api/users.get_current_user` sin credenciales = 401; `/auth.login` exige HTTP Basic (JSON plano = 401).
  Usuario Jenkinsless/cliente SDK: `access_key=username`, `secret_key=password` (ClearML 2.x unificó claves).
- **Aislamiento**: NetworkPolicies (§docs/network.md) — DBs solo intra-namespace.
- **Sin exposición de DBs**: Mongo/ES/Dragonfly sin NodePort ni Ingress.
- **Secrets fuera de Git**: `values-secret.yaml` y `.admin-credentials` gitignored + 600; `make scan`
  (`scripts/secret-scan.sh`) falla si un valor vivo aparece en ficheros versionados.
- **Chart secrets**: claves apiserver/fileserver/readiness/test + token secret aleatorias (hex40).
- **SELinux/UID**: pods con UIDs de imagen (ES 1000, mongo 1001, dragonfly dfly); sin `privileged`,
  salvo initContainer `configure-sysctl` que el post-renderer **elimina**.
- **Sin cambios globales de host**: `vm.max_map_count` intacto (65530) → ES con `allow_mmap:false`.
- **`0777` en dirs de datos**: necesario por UIDs distintos de imágenes (no unificables sin rebuild);
  compensado con 1 nodo fijo, sin exposición y NetworkPolicy.

## Riesgos aceptados (documentados)
1. **MongoDB sin auth**: chart no soporta credenciales (apiserver usa conn string sin user/pass; activarlo
   rompería el despliegue). Mitigado: sin NodePort + default-deny + solo intra-ns. Riesgo residual: pod
   malicioso dentro de ns `clearml`.
2. **Elasticsearch sin auth**: `xpack.security.enabled: false` (chart requiere mantenerlo para
   `clearml_backup`/probes); mismo aislamiento que Mongo.
3. **Dragonfly sin auth** (6379 intra-ns).
4. **NFS sync=disabled**: pérdida de escrituras recientes ante corte del NAS (afecta artefactos y backups ES).
   No afecta integridad de DBs (viven en NVMe local).
5. **Admin único** (fixed user, role implícito). Crear usuarios adicionales vía UI (admin →
   Settings → Users) y/o SSO cuando exista proveedor.
6. **Sin SOPS/age/trivy instalados** en <master-node>: mecanismo equivalente = generación aleatoria +
   gitignore + scan. Pendiente instalar sops+age y escanear imágenes (trivy) si operador lo quiere.

## Qué NO se ha tocado
Cloudflare tunnel/dominios, K3s, `vm.max_map_count`, servicios de otros namespaces, PV/PVC existentes
(otros namespaces del cluster), config global NFS.
