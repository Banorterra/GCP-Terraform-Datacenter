#!/usr/bin/env bash
# Regenera las tablas de terraform-docs (inputs, outputs, providers, módulos, recursos) en el README de cada
# etapa y módulo. Con --check no escribe nada: falla si algún README no coincide con el código.
set -euo pipefail
cd "$(dirname "$0")/.."

# Raíces documentadas. Las raíces envs/<env> de las etapas 3 y 4 solo llaman a un módulo (documentado aquí);
# la etapa 5 se agrega cuando tenga código propio.
ROOTS=(
  stages/0-bootstrap
  stages/1-org
  stages/2-security
  stages/3-networks/envs/shared
  modules/app-project
  modules/kms
  modules/network-spoke
)

mode=inject
[[ "${1:-}" == "--check" ]] && mode=check

status=0
for dir in "${ROOTS[@]}"; do
  if [[ "$mode" == check ]]; then
    terraform-docs -c .terraform-docs.yml --output-check "$dir" >/dev/null 2>&1 || { echo "Desactualizado: $dir/README.md"; status=1; }
  else
    terraform-docs -c .terraform-docs.yml "$dir"
  fi
done
[[ $status -eq 0 && "$mode" == check ]] && echo "Todos los README están al día."
exit $status
