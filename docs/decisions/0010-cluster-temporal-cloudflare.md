# 0010 — Clúster K3s temporal, Cloudflare estable y archivo OVH/Hetzner

## Estado

Aceptada, 2026-12-30. La parte de túnel/hostnames públicos de ClearML queda
sustituida operativamente por ADR-0015 (ClearML privado por red privada); el
archivo histórico se conserva.

## Contexto

ClearML OSS se aloja inicialmente en un nodo del clúster K3s temporal. No se contrata VPS. La cuenta Cloudflare comunitaria debe ser independiente de la personal. OVH VPS-4 y Hetzner Cloud ya no son arquitectura activa.

## Decisión

- Archivar en `archive/` Terraform OVH/Hetzner, módulos exclusivos, roles Ansible exclusivos del VPS, variables/ejemplos/imports/tests y docs obsoletas.
- Mantener `terraform/` activo sólo para Cloudflare (túnel remoto `cl-prod-clearml`, DNS, Access) y `kubernetes/` para el conector.
- Dominios e identidades Access son la interfaz estable; cambiar de clúster K3s a VPS o a Object Storage no cambia hostnames ni identidades.
- No compartir state ni credenciales con infraestructura personal.
- Validar Access también en el origin (`origin_request.access.required=true` con `team_name` y `aud_tag`) y hacer que DNS/config del túnel dependan de las aplicaciones Access; sin esa validación el túnel podría servir tráfico antes de que Access esté listo.

## Consecuencias y riesgos

- Dependencia temporal de un nodo personal: mitigar con migración reproducible y backups fuera del nodo.
- Estado Terraform puede contener tokens/servicios; cifrar backend y restringir acceso.
- Cloudflare proxy limita cuerpos grandes; usar Object Storage S3 comunitario para checkpoints/datasets.
- Access con Service Tokens requiere cabeceras en SDK/Agent; WARP con rutas privadas por hostname es la alternativa a probar, nunca rutas CIDR amplias del clúster.
- Universal SSL no cubre dos niveles: defaults de un nivel; si se usan multinivel, Advanced Certificate Manager o quedar documentado.

## Recuperación de módulos archivados

Los archivos están en `archive/ovh/`, `archive/ansible-vps/`, `archive/hetzner/` y `archive/cloudflare-v4-future/`. Para reutilizarlos: copiar a un directorio nuevo (no moverlos dentro de roots activos), revisar provider/schema y tests, y nunca reutilizar state sin importación explícita. El README de archivo describe el procedimiento.
