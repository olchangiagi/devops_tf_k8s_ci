#!/usr/bin/env bash
set -Eeuo pipefail

# 梨낆엫: WEB/WAS 而⑦뀒?대꼫 ?대?吏瑜?鍮뚮뱶?섍퀬 ECR??Push?쒕떎.
# ?ν썑 ???뚯씪????븷? GitHub Actions CI Workflow濡??댁쟾?쒕떎.
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
INFRA_DIR="${PROJECT_ROOT}/infra"
IMAGE_TAG="${IMAGE_TAG:-k8s-auto}"

required_commands=(terraform aws docker)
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

if ! docker info >/dev/null 2>&1; then
  echo "[ERROR] Docker daemon???ㅽ뻾 以묒씠 ?꾨떃?덈떎." >&2
  exit 1
fi

AWS_REGION="$(terraform -chdir="${INFRA_DIR}" output -raw aws_region)"
WEB_REPO="$(terraform -chdir="${INFRA_DIR}" output -raw web_ecr_repository_url)"
WAS_REPO="$(terraform -chdir="${INFRA_DIR}" output -raw was_ecr_repository_url)"
ECR_REGISTRY="${WEB_REPO%%/*}"

echo "[1/3] ECR 濡쒓렇??
aws ecr get-login-password --region "${AWS_REGION}" \
  | docker login --username AWS --password-stdin "${ECR_REGISTRY}"

echo "[2/3] WEB ?대?吏 鍮뚮뱶 諛?Push: ${WEB_REPO}:${IMAGE_TAG}"
docker build --platform linux/amd64 -t "${WEB_REPO}:${IMAGE_TAG}" "${PROJECT_ROOT}/apps/web"
docker push "${WEB_REPO}:${IMAGE_TAG}"

echo "[3/3] WAS ?대?吏 鍮뚮뱶 諛?Push: ${WAS_REPO}:${IMAGE_TAG}"
docker build --platform linux/amd64 -t "${WAS_REPO}:${IMAGE_TAG}" "${PROJECT_ROOT}/apps/was"
docker push "${WAS_REPO}:${IMAGE_TAG}"

echo
echo "?대?吏 Push ?꾨즺"
echo "WEB_IMAGE=${WEB_REPO}:${IMAGE_TAG}"
echo "WAS_IMAGE=${WAS_REPO}:${IMAGE_TAG}"
echo "?ㅼ쓬 ?④퀎???숈씪??IMAGE_TAG=${IMAGE_TAG} 媛믪쓣 ?ъ슜?댁빞 ?⑸땲??"
echo "?ㅼ쓬 ?④퀎: ./project.sh secret"
