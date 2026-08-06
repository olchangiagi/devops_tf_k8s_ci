#!/usr/bin/env bash
set -Eeuo pipefail

# ?꾩옱 ?뚯씪 ?꾩튂:
# scripts/ci/linux/setup-all.sh
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ?꾨줈?앺듃 猷⑦듃:
# scripts/ci/linux ???꾨줈?앺듃 猷⑦듃源뚯? ../../..
ROOT_DIR="$(cd "${SCRIPT_DIR}/../../.." && pwd)"

TARGET_REPOSITORY=""
AUTO_APPROVE="false"

usage() {
  cat <<'USAGE'
?ъ슜踰?
  ./setup-ci.sh [OWNER/REPO] [--auto-approve]
  ./project.sh ci-setup [OWNER/REPO] [--auto-approve]

?덉떆:
  ./setup-ci.sh GitHub_ID/tf-k8s-ci
  ./setup-ci.sh GitHub_ID/tf-k8s-ci --auto-approve
USAGE
}

# ?꾨떖諛쏆? 紐낅졊???몄닔瑜?遺꾩꽍?쒕떎.
for argument in "$@"; do
  case "${argument}" in
    --auto-approve|-auto-approve)
      AUTO_APPROVE="true"
      ;;

    -h|--help)
      usage
      exit 0
      ;;

    -*)
      echo "[ERROR] 吏?먰븯吏 ?딅뒗 ?듭뀡?낅땲?? ${argument}" >&2
      usage >&2
      exit 1
      ;;

    *)
      if [[ -n "${TARGET_REPOSITORY}" ]]; then
        echo "[ERROR] GitHub Repository???섎굹留?吏?뺥븷 ???덉뒿?덈떎." >&2
        usage >&2
        exit 1
      fi

      TARGET_REPOSITORY="${argument}"
      ;;
  esac
done

echo
echo "============================================================"
echo "[1/5] CI ?ъ쟾 ?ㅼ젙??寃?ы빀?덈떎."
echo "============================================================"

# VERIFY_ARGS?먮뒗 泥섏쓬遺??媛믪씠 ?ㅼ뼱媛誘濡?# macOS Bash 3.2??鍮?諛곗뿴 臾몄젣媛 諛쒖깮?섏? ?딅뒗??
VERIFY_ARGS=(
  --root "${ROOT_DIR}"
)

if [[ -n "${TARGET_REPOSITORY}" ]]; then
  VERIFY_ARGS+=(
    --repo "${TARGET_REPOSITORY}"
  )
fi

python3 \
  "${ROOT_DIR}/scripts/ci/verify_ci_config.py" \
  "${VERIFY_ARGS[@]}"

echo
echo "============================================================"
echo "[2/5] GitHub Actions CI??AWS ?명봽?쇰? 諛섏쁺?⑸땲??"
echo "============================================================"

# macOS 湲곕낯 Bash 3.2?먯꽌??set -u ?곹깭?먯꽌
# 鍮?諛곗뿴??李몄“?섎㈃ unbound variable ?ㅻ쪟媛 諛쒖깮?????덈떎.
# ?곕씪??諛곗뿴???ъ슜?섏? ?딄퀬 議곌굔???곕씪 吏곸젒 ?ㅽ뻾?쒕떎.
if [[ "${AUTO_APPROVE}" == "true" ]]; then
  "${SCRIPT_DIR}/infra-apply.sh" --auto-approve
else
  "${SCRIPT_DIR}/infra-apply.sh"
fi

echo
echo "============================================================"
echo "[3/5] GitHub Repository Variables瑜??깅줉?⑸땲??"
echo "============================================================"

if [[ -n "${TARGET_REPOSITORY}" ]]; then
  "${SCRIPT_DIR}/configure-github-variables.sh" \
    "${TARGET_REPOSITORY}"
else
  "${SCRIPT_DIR}/configure-github-variables.sh"
fi

echo
echo "============================================================"
echo "[4/5] 濡쒖뺄 CI 援ъ꽦??寃利앺빀?덈떎."
echo "============================================================"

"${SCRIPT_DIR}/validate.sh"

echo
echo "============================================================"
echo "[5/5] AWS? GitHub CI ?곌껐 ?곹깭瑜??뺤씤?⑸땲??"
echo "============================================================"

if [[ -n "${TARGET_REPOSITORY}" ]]; then
  "${SCRIPT_DIR}/verify-github.sh" \
    "${TARGET_REPOSITORY}"
else
  "${SCRIPT_DIR}/verify-github.sh"
fi

echo
echo "============================================================"
echo "CI 以鍮??꾩껜 ?꾨즺"
echo "============================================================"
echo
echo "?ㅼ쓬 紐낅졊?쇰줈 GitHub??諛섏쁺?섏꽭??"
echo
echo 'git add .'
echo 'git commit -m "feat: add GitHub Actions CI with AWS OIDC"'
echo 'git push origin main'
echo