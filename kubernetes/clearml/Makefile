SHELL := /bin/sh
CHART_VERSION ?= 7.15.0
export KUBECONFIG ?= /etc/rancher/k3s/k3s.yaml
export NODE_NAME ?= $(shell [ -f .env ] && . ./.env && echo $$NODE_NAME)

.PHONY: secrets chart lint render validate deploy status backup scan

secrets:
	./scripts/generate-secrets.sh

chart:
	CHART_VERSION=$(CHART_VERSION) ./scripts/fetch-chart.sh

lint: chart
	./scripts/render-env.sh && helm lint charts/clearml -f .render/values.yaml $(if $(wildcard values-secret.yaml),-f values-secret.yaml)
	sh -n scripts/*.sh

scan:
	./scripts/secret-scan.sh

render: chart
	./scripts/render.sh

validate: lint render
	@if [ -f values-secret.yaml ]; then \
	  kubectl apply --dry-run=server -f namespace.yml -f storageclass.yml -f .render/env/storage.yml \
	    -f .render/env/pvc.yml -f .render/env/quota.yml -f .render/env/networkpolicy.yml -f .render/env/backups.yml >/dev/null && echo "server dry-run OK"; \
	else echo "no values-secret.yaml: run make secrets first"; exit 1; fi

deploy: chart validate
	./scripts/deploy.sh

status:
	./scripts/status.sh

backup:
	./scripts/backup.sh
