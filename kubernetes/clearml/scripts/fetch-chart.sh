#!/bin/sh
# Pinned upstream chart (repo https://clearml.github.io/clearml-helm-charts) into charts/ (gitignored). Same version as Makefile CHART_VERSION.
set -e
cd "$(dirname "$0")/.."
CHART_VERSION="${CHART_VERSION:-7.15.0}"
mkdir -p charts
helm pull clearml --repo https://clearml.github.io/clearml-helm-charts --version "$CHART_VERSION" --untar --untardir charts
grep -q "version: ${CHART_VERSION}" charts/clearml/Chart.yaml
echo "chart clearml ${CHART_VERSION} in charts/clearml"
