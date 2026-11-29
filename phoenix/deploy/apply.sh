#!/usr/bin/env bash
set -euo pipefail

# Deploys the Phoenix chess app and its Cloudflare tunnel to k3s. Safe to rerun.
#
#   IMAGE_TAG=<git sha> ./phoenix/deploy/apply.sh                      # on ideafix
#   KUBECTL="ssh ideafix kubectl --kubeconfig .kube/config" IMAGE_TAG=<sha> ./phoenix/deploy/apply.sh  # from a laptop

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${SCRIPT_DIR}/.env"
NS=chess-phoenix
read -r -a KUBECTL <<<"${KUBECTL:-kubectl}"

if [[ -f "${ENV_FILE}" ]]; then
  set -a
  # shellcheck disable=SC1090
  source "${ENV_FILE}"
  set +a
fi

IMAGE_TAG="${IMAGE_TAG:-$(git -C "${SCRIPT_DIR}" rev-parse HEAD)}"

kube() { "${KUBECTL[@]}" "$@"; }

kube create namespace "${NS}" --dry-run=client -o yaml | kube apply -f - >/dev/null

if [[ -n "${INFISICAL_CLIENT_ID:-}" ]]; then
  kube -n "${NS}" create secret generic infisical-universal-auth \
    --from-literal=clientId="${INFISICAL_CLIENT_ID}" \
    --from-literal=clientSecret="${INFISICAL_CLIENT_SECRET:?Set INFISICAL_CLIENT_SECRET}" \
    --dry-run=client -o yaml | kube apply -f -

  kube apply -f - <<YAML
apiVersion: secrets.infisical.com/v1alpha1
kind: InfisicalSecret
metadata:
  name: chess-phoenix-secrets
  namespace: ${NS}
spec:
  hostAPI: http://infisical-infisical-standalone-infisical.infisical.svc.cluster.local:8080/api
  syncConfig:
    resyncInterval: 60s
    instantUpdates: false
  authentication:
    universalAuth:
      credentialsRef:
        secretName: infisical-universal-auth
        secretNamespace: ${NS}
      secretsScope:
        projectSlug: ${INFISICAL_PROJECT_SLUG:?Set INFISICAL_PROJECT_SLUG}
        envSlug: ${INFISICAL_ENV_SLUG:-prod}
        secretsPath: "${INFISICAL_SECRETS_PATH:-/chess-phoenix}"
  managedKubeSecretReferences:
    - secretName: chess-phoenix-secrets
      secretNamespace: ${NS}
      creationPolicy: Owner
      template:
        includeAllSecrets: false
        data:
          SECRET_KEY_BASE: "{{ .SECRET_KEY_BASE.Value }}"
          TUNNEL_TOKEN: "{{ .TUNNEL_TOKEN.Value }}"
YAML

  kube -n "${NS}" wait infisicalsecret/chess-phoenix-secrets \
    --for=condition=secrets.infisical.com/ReadyToSyncSecrets --timeout=120s || true
elif [[ -n "${TUNNEL_TOKEN:-}" ]]; then
  existing_key="$(kube -n "${NS}" get secret chess-phoenix-secrets -o jsonpath='{.data.SECRET_KEY_BASE}' 2>/dev/null | base64 -d || true)"
  kube -n "${NS}" create secret generic chess-phoenix-secrets \
    --from-literal=SECRET_KEY_BASE="${SECRET_KEY_BASE:-${existing_key:-$(openssl rand -base64 48 | tr -d '\n')}}" \
    --from-literal=TUNNEL_TOKEN="${TUNNEL_TOKEN}" \
    --dry-run=client -o yaml | kube apply -f - >/dev/null
fi

if ! kube -n "${NS}" get secret chess-phoenix-secrets >/dev/null 2>&1; then
  cat >&2 <<'EOF'
Missing secret/chess-phoenix-secrets. Provide either the Infisical machine identity
(INFISICAL_CLIENT_ID, INFISICAL_CLIENT_SECRET, INFISICAL_PROJECT_SLUG) with these keys at
/chess-phoenix, or TUNNEL_TOKEN directly in phoenix/deploy/.env:

  SECRET_KEY_BASE=<mix phx.gen.secret, generated if absent>
  TUNNEL_TOKEN=<token of the Cloudflare tunnel routing chess-v2.gertjvr.com>
EOF
  exit 1
fi

sed "s#ghcr.io/gertjvr/chess-phoenix:IMAGE_TAG#ghcr.io/gertjvr/chess-phoenix:${IMAGE_TAG}#" "${SCRIPT_DIR}/k8s.yml" | kube apply -f -
kube -n "${NS}" rollout status deployment/chess-phoenix --timeout=180s
kube -n "${NS}" rollout status deployment/cloudflared --timeout=120s
