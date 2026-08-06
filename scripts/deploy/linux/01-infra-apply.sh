#!/usr/bin/env bash
set -Eeuo pipefail

# 梨낆엫: Terraform ?명봽???앹꽦 + 濡쒖뺄 kubectl ?곌껐源뚯?留??섑뻾?쒕떎.
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
INFRA_DIR="${PROJECT_ROOT}/infra"

required_commands=(terraform aws kubectl)
for command_name in "${required_commands[@]}"; do
  if ! command -v "${command_name}" >/dev/null 2>&1; then
    echo "[ERROR] ?꾩닔 紐낅졊??李얠쓣 ???놁뒿?덈떎: ${command_name}" >&2
    exit 1
  fi
done

if ! aws sts get-caller-identity >/dev/null 2>&1; then
  echo "[ERROR] AWS CLI ?몄쬆???꾩슂?⑸땲??" >&2
  exit 1
fi

if [[ ! -f "${INFRA_DIR}/terraform.tfvars" ]]; then
  echo "[ERROR] ${INFRA_DIR}/terraform.tfvars ?뚯씪???놁뒿?덈떎." >&2
  echo "       terraform.tfvars.example??蹂듭궗????媛믪쓣 ?뺤씤?섏꽭??" >&2
  exit 1
fi

echo "[1/3] Terraform init"
terraform -chdir="${INFRA_DIR}" init

echo "[2/3] Terraform apply"
terraform -chdir="${INFRA_DIR}" apply -auto-approve

AWS_REGION="$(terraform -chdir="${INFRA_DIR}" output -raw aws_region)"
CLUSTER_NAME="$(terraform -chdir="${INFRA_DIR}" output -raw cluster_name)"

echo "[3/3] kubeconfig 媛깆떊 諛?Metrics Server ?뺤씤"
aws eks update-kubeconfig --region "${AWS_REGION}" --name "${CLUSTER_NAME}"
kubectl rollout status deployment/metrics-server -n kube-system --timeout=15m

echo
printf '?명봽??以鍮??꾨즺\nCluster: %s\nRegion : %s\n' "${CLUSTER_NAME}" "${AWS_REGION}"
echo "?ㅼ쓬 ?④퀎: ./project.sh image"
