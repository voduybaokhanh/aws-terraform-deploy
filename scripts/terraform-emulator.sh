#!/usr/bin/env bash
# Run Terraform (in Docker) against the local AWS Emulator, never against real AWS.
# Usage: scripts/terraform-emulator.sh init|validate|apply|destroy|<any terraform subcommand> [args...]
# Start the emulator first: scripts/emulator.sh up
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
tf_image="${TERRAFORM_IMAGE:-hashicorp/terraform:1.9.8}"
endpoint="https://127.0.0.1:9297"

cmd="${1:?usage: $0 init|validate|apply|destroy|<terraform subcommand> [args...]}"
shift
case "$cmd" in
  plan | apply | destroy | refresh)
    [ -f "$root/.emulator/ca.pem" ] || { echo "missing .emulator/ca.pem: run scripts/emulator.sh up" >&2; exit 1; }
    ;;
esac
extra=()
case "$cmd" in
  apply | destroy) extra=(-auto-approve -input=false) ;;
esac

# --network host reaches the emulator on 127.0.0.1; the dummy credentials are accepted because auth is off.
exec docker run --rm --network host -u "$(id -u):$(id -g)" \
  -v "$root/infra/terraform:/work" -v "$root/.emulator/ca.pem:/ca.pem:ro" -w /work \
  -e HOME=/tmp \
  -e TF_IN_AUTOMATION=1 -e TF_CLI_ARGS=-no-color \
  -e TF_VAR_emulator_endpoint="$endpoint" \
  -e AWS_CA_BUNDLE=/ca.pem \
  -e SSL_CERT_FILE=/ca.pem \
  -e AWS_DISABLE_HOST_PREFIX_INJECTION=true \
  -e AWS_ACCESS_KEY_ID=test -e AWS_SECRET_ACCESS_KEY=test -e AWS_DEFAULT_REGION=us-east-1 \
  "$tf_image" "$cmd" ${extra[@]+"${extra[@]}"} "$@"
