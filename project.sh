#!/usr/bin/env bash
set -Eeuo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COMMAND="${1:-help}"
[[ $# -gt 0 ]] && shift || true

usage() {
  cat <<'USAGE'
?ъ슜踰? ./project.sh <紐낅졊> [?듭뀡]

理쒖큹 援ъ텞/諛고룷
  deploy                  ?명봽???앹꽦 ???대?吏 Push ??Secret ??Kubernetes 諛고룷
  infra                   Terraform ?명봽?쇰쭔 ?앹꽦?섍퀬 kubeconfig ?곌껐
  image                   WEB/WAS ?대?吏瑜?鍮뚮뱶?섏뿬 ECR Push
  secret                  RDS ?뺣낫瑜?Kubernetes Secret?쇰줈 ?숆린??  k8s                     tf-k8s-cd Manifest瑜??섎룞 ?곸슜

?댁쁺
  status                  EKS 諛??좏뵆由ъ??댁뀡 ?곹깭 ?뺤씤
  destroy                 Kubernetes 由ъ냼?ㅼ? Terraform ?명봽????젣

CI
  ci-setup [OWNER/REPO]   OIDC/IAM 諛섏쁺 ??GitHub 蹂???깅줉 ??濡쒖뺄 寃利?  ci-validate             Terraform/Docker 濡쒖뺄 CI 寃利앸쭔 ?섑뻾
  ci-check [OWNER/REPO]   GitHub 蹂?? IAM Role, ECR, Workflow ?곌껐 ?뺤씤

?덉떆
  IMAGE_TAG=k8s-auto ./project.sh deploy
  ./project.sh ci-setup GitHub_ID/tf-k8s-ci
  ./project.sh ci-check GitHub_ID/tf-k8s-ci
  ./project.sh status
  ./project.sh destroy
USAGE
}

case "${COMMAND}" in
  deploy)
    exec "${PROJECT_ROOT}/scripts/deploy/linux/deploy-all.sh" "$@"
    ;;
  infra)
    exec "${PROJECT_ROOT}/scripts/deploy/linux/01-infra-apply.sh" "$@"
    ;;
  image)
    exec "${PROJECT_ROOT}/scripts/deploy/linux/02-image-build-push.sh" "$@"
    ;;
  secret)
    exec "${PROJECT_ROOT}/scripts/deploy/linux/03-secret-sync.sh" "$@"
    ;;
  k8s)
    exec "${PROJECT_ROOT}/scripts/deploy/linux/04-k8s-deploy.sh" "$@"
    ;;
  status)
    exec "${PROJECT_ROOT}/scripts/ops/linux/status.sh" "$@"
    ;;
  destroy)
    exec "${PROJECT_ROOT}/scripts/ops/linux/destroy.sh" "$@"
    ;;
  ci-setup)
    exec "${PROJECT_ROOT}/scripts/ci/linux/setup-all.sh" "$@"
    ;;
  ci-validate)
    exec "${PROJECT_ROOT}/scripts/ci/linux/validate.sh" "$@"
    ;;
  ci-check)
    exec "${PROJECT_ROOT}/scripts/ci/linux/verify-github.sh" "$@"
    ;;
  help|-h|--help)
    usage
    ;;
  *)
    echo "[ERROR] ?????녿뒗 紐낅졊: ${COMMAND}" >&2
    echo >&2
    usage >&2
    exit 1
    ;;
esac
