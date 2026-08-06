#!/usr/bin/env bash
set -Eeuo pipefail

# ?명솚???듯빀 ?ㅽ뻾湲? Source Repository??1~3?④퀎? GitOps Manifest瑜??ъ슜?섎뒗 4?④퀎瑜??쒖꽌?濡??몄텧?쒕떎.
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
export APP_NAMESPACE="${APP_NAMESPACE:-de-ai-08}"
export IMAGE_TAG="${IMAGE_TAG:-k8s-auto}"

"${PROJECT_ROOT}/scripts/deploy/linux/01-infra-apply.sh"
"${PROJECT_ROOT}/scripts/deploy/linux/02-image-build-push.sh"
"${PROJECT_ROOT}/scripts/deploy/linux/03-secret-sync.sh"
"${PROJECT_ROOT}/scripts/deploy/linux/04-k8s-deploy.sh"

echo
echo "?꾩껜 ?섎룞 諛고룷 ?꾨즺"
echo "Namespace: ${APP_NAMESPACE}"
echo "Image Tag: ${IMAGE_TAG}"
