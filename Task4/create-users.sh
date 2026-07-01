#!/usr/bin/env bash
# Создание пользователей Kubernetes (CSR + сертификаты).
# Пункт 3 задания: не менее двух пользователей с привязкой к группам.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
USERS_DIR="${SCRIPT_DIR}/users"
mkdir -p "${USERS_DIR}"

CLUSTER_NAME="$(kubectl config view --minify -o jsonpath='{.clusters[0].name}')"
APISERVER="$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}')"
CA_FILE="${USERS_DIR}/ca.crt"

kubectl config view --minify --raw -o jsonpath='{.clusters[0].cluster.certificate-authority-data}' \
  | base64 -d > "${CA_FILE}"

# name:group — группа попадает в поле O= сертификата для RBAC
USERS=(
  "security-admin:security-admins"
  "business-analyst:business-viewers"
  "devops-engineer:devops-engineers"
  "app-developer:developers"
)

b64() {
  base64 < "$1" | tr -d '\n'
}

for entry in "${USERS[@]}"; do
  USERNAME="${entry%%:*}"
  GROUP="${entry##*:}"
  USER_DIR="${USERS_DIR}/${USERNAME}"
  mkdir -p "${USER_DIR}"

  openssl genrsa -out "${USER_DIR}/${USERNAME}.key" 2048 2>/dev/null
  openssl req -new \
    -key "${USER_DIR}/${USERNAME}.key" \
    -out "${USER_DIR}/${USERNAME}.csr" \
    -subj "/CN=${USERNAME}/O=${GROUP}"

  CSR_B64="$(b64 "${USER_DIR}/${USERNAME}.csr")"

  kubectl delete csr "${USERNAME}-csr" --ignore-not-found >/dev/null 2>&1 || true

  kubectl apply -f - <<EOF
apiVersion: certificates.k8s.io/v1
kind: CertificateSigningRequest
metadata:
  name: ${USERNAME}-csr
spec:
  request: ${CSR_B64}
  signerName: kubernetes.io/kube-apiserver-client
  usages:
    - client auth
  expirationSeconds: 31536000
EOF

  kubectl certificate approve "${USERNAME}-csr" >/dev/null
  kubectl get csr "${USERNAME}-csr" -o jsonpath='{.status.certificate}' \
    | base64 -d > "${USER_DIR}/${USERNAME}.crt"

  KUBECONFIG_FILE="${USER_DIR}/kubeconfig"
  kubectl config set-cluster "${CLUSTER_NAME}" \
    --certificate-authority="${CA_FILE}" \
    --server="${APISERVER}" \
    --embed-certs=true \
    --kubeconfig="${KUBECONFIG_FILE}" >/dev/null
  kubectl config set-credentials "${USERNAME}" \
    --client-certificate="${USER_DIR}/${USERNAME}.crt" \
    --client-key="${USER_DIR}/${USERNAME}.key" \
    --embed-certs=true \
    --kubeconfig="${KUBECONFIG_FILE}" >/dev/null
  kubectl config set-context "${USERNAME}@${CLUSTER_NAME}" \
    --cluster="${CLUSTER_NAME}" \
    --user="${USERNAME}" \
    --kubeconfig="${KUBECONFIG_FILE}" >/dev/null
  kubectl config use-context "${USERNAME}@${CLUSTER_NAME}" --kubeconfig="${KUBECONFIG_FILE}" >/dev/null

  echo "✓ user ${USERNAME} (group: ${GROUP}) → ${KUBECONFIG_FILE}"
done

echo "Готово. Сертификаты и kubeconfig — в каталоге ${USERS_DIR}/"
