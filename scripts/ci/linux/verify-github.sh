#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
INFRA_DIR="${ROOT_DIR}/infra"
TARGET_REPOSITORY="${1:-}"

for command_name in terraform gh aws python3; do
  if ! command -v "${command_name}" >/dev/null 2>&1; then
    echo "[ERROR] ?꾩닔 紐낅졊??李얠쓣 ???놁뒿?덈떎: ${command_name}" >&2
    exit 1
  fi
done

if ! gh auth status >/dev/null 2>&1; then
  echo "[ERROR] GitHub CLI 濡쒓렇?몄씠 ?꾩슂?⑸땲?? gh auth login" >&2
  exit 1
fi

if [[ -z "${TARGET_REPOSITORY}" ]]; then
  TARGET_REPOSITORY="$(cd "${ROOT_DIR}" && gh repo view --json nameWithOwner --jq '.nameWithOwner')"
fi

python3 "${ROOT_DIR}/scripts/ci/verify_ci_config.py" --root "${ROOT_DIR}" --repo "${TARGET_REPOSITORY}"

AWS_REGION="$(terraform -chdir="${INFRA_DIR}" output -raw aws_region)"
AWS_ROLE_ARN="$(terraform -chdir="${INFRA_DIR}" output -raw github_actions_ci_role_arn)"
ECR_WEB_REPOSITORY="$(terraform -chdir="${INFRA_DIR}" output -raw web_ecr_repository_name)"
ECR_WAS_REPOSITORY="$(terraform -chdir="${INFRA_DIR}" output -raw was_ecr_repository_name)"

if [[ -z "${AWS_ROLE_ARN}" || "${AWS_ROLE_ARN}" == "null" ]]; then
  echo "[ERROR] GitHub Actions CI Role Terraform Output???놁뒿?덈떎." >&2
  echo "        enable_github_actions_ci=true濡?Terraform Apply媛 ?꾨즺?섏뿀?붿? ?뺤씤?섏꽭??" >&2
  exit 1
fi

check_variable() {
  local variable_name="$1"
  local expected_value="$2"
  local actual_value

  actual_value="$(gh variable get "${variable_name}" --repo "${TARGET_REPOSITORY}" 2>/dev/null || true)"
  if [[ -z "${actual_value}" ]]; then
    echo "[ERROR] GitHub Repository variable???놁뒿?덈떎: ${variable_name}" >&2
    return 1
  fi
  if [[ "${actual_value}" != "${expected_value}" ]]; then
    echo "[ERROR] GitHub Repository variable 媛믪씠 Terraform Output怨??ㅻ쫭?덈떎: ${variable_name}" >&2
    echo "        GitHub : ${actual_value}" >&2
    echo "        Terraform: ${expected_value}" >&2
    return 1
  fi
  echo "[OK] GitHub variable ${variable_name}"
}

check_variable AWS_REGION "${AWS_REGION}"
check_variable AWS_ROLE_ARN "${AWS_ROLE_ARN}"
check_variable ECR_WEB_REPOSITORY "${ECR_WEB_REPOSITORY}"
check_variable ECR_WAS_REPOSITORY "${ECR_WAS_REPOSITORY}"

ROLE_NAME="${AWS_ROLE_ARN##*/}"
aws iam get-role --role-name "${ROLE_NAME}" >/dev/null
echo "[OK] AWS IAM Role: ${ROLE_NAME}"

aws ecr describe-repositories --region "${AWS_REGION}" --repository-names "${ECR_WEB_REPOSITORY}" "${ECR_WAS_REPOSITORY}" >/dev/null
echo "[OK] ECR repositories: ${ECR_WEB_REPOSITORY}, ${ECR_WAS_REPOSITORY}"

if gh workflow view ci.yml --repo "${TARGET_REPOSITORY}" >/dev/null 2>&1; then
  echo "[OK] GitHub Workflow ?깅줉 ?뺤씤: ci.yml"
else
  echo "[WARN] GitHub?먯꽌 ci.yml???꾩쭅 李얠? 紐삵뻽?듬땲?? 理쒖큹 git push ???ㅼ떆 ?뺤씤?섏꽭??"
fi

echo
echo "CI ?먭꺽 ?ㅼ젙 ?뺤씤 ?꾨즺: ${TARGET_REPOSITORY}"
