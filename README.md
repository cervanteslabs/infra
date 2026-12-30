# CervantesLabs Infra

Infraestructura como código: Kubernetes/Helm y Terraform para servicios de CervantesLabs.

## Contenido

- [`kubernetes/clearml/`](kubernetes/clearml/README.md) — despliegue ClearML OSS 2.0 en clúster K3s (chart 7.15.0).

## Secretos y valores de entorno

- `values-secret.yaml` y `.admin-credentials` nunca se commitean; `values-secret.example.yaml` documenta placeholders.
- `params.env` (copiar de `params.env.example`) guarda los valores propios de cada entorno (nodo, IPs, CIDRs,
  rutas host) y está gitignored; los manifests usan `*.example`/placeholders `${VAR}`.
- `terraform.tfvars` real nunca se commitea (`*.example` con placeholders).

## Uso

```bash
cd kubernetes/clearml
cp params.env.example .env
make validate   # helm lint + render + server dry-run
make deploy
```
