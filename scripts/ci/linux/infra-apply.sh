#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
INFRA_DIR="${ROOT_DIR}/infra"
AUTO_APPROVE="false"
[[ "${1:-}" == "--auto-approve" || "${1:-}" == "-auto-approve" ]] && AUTO_APPROVE="true"
PLAN_FILE="$(mktemp "${TMPDIR:-/tmp}/tf-k8s-ci.XXXXXX")"
trap 'rm -f "${PLAN_FILE}"' EXIT

for command_name in terraform aws; do
  if ! command -v "${command_name}" >/dev/null 2>&1; then
    echo "[ERROR] ?꾩닔 紐낅졊??李얠쓣 ???놁뒿?덈떎: ${command_name}" >&2
    exit 1
  fi
done

if [[ ! -f "${INFRA_DIR}/terraform.tfvars" ]]; then
  echo "[ERROR] ${INFRA_DIR}/terraform.tfvars ?뚯씪???놁뒿?덈떎." >&2
  echo "        terraform.tfvars.example??蹂듭궗????媛믪쓣 ?뺤씤?섏꽭??" >&2
  exit 1
fi

if ! aws sts get-caller-identity >/dev/null 2>&1; then
  echo "[ERROR] AWS CLI ?몄쬆???꾩슂?⑸땲??" >&2
  exit 1
fi

echo "[1/5] Terraform ?뺤떇 ?뺣━"
terraform -chdir="${INFRA_DIR}" fmt -recursive

echo "[2/5] Terraform 珥덇린??
terraform -chdir="${INFRA_DIR}" init

echo "[3/5] Terraform 寃利?
terraform -chdir="${INFRA_DIR}" validate

echo "[4/5] Terraform Plan ?앹꽦"
terraform -chdir="${INFRA_DIR}" plan -out="${PLAN_FILE}"

if [[ "${AUTO_APPROVE}" != "true" ]]; then
  read -r -p "??Terraform Plan???곸슜?섏떆寃좎뒿?덇퉴? [y/N]: " answer
  [[ "${answer}" =~ ^[Yy]$ ]] || { echo "Terraform Apply瑜?痍⑥냼?덉뒿?덈떎."; exit 0; }
fi

echo "[5/5] Terraform ?곸슜"
terraform -chdir="${INFRA_DIR}" apply "${PLAN_FILE}"

echo
echo "GitHub Actions CI??AWS 由ъ냼??諛섏쁺 ?꾨즺"
terraform -chdir="${INFRA_DIR}" output -raw github_actions_ci_role_arn
echo
