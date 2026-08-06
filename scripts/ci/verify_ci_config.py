#!/usr/bin/env python3
"""tf-k8s-ci???꾩닔 CI ?뚯씪怨?terraform.tfvars ?ㅼ젙???ъ쟾 ?먭??쒕떎."""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

ASSIGNMENT_RE = re.compile(
    r'^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*("(?:[^"\\]|\\.)*"|true|false|[-+]?\d+(?:\.\d+)?)\s*(?:#.*)?$'
)
PLACEHOLDERS = {
    "YOUR_GITHUB_ID",
    "GITHUB_ID",
    "CHANGE_ME",
    "REPLACE_ME",
    "蹂몄씤_GITHUB_ID",
}


def parse_scalar(value: str) -> object:
    if value == "true":
        return True
    if value == "false":
        return False
    if value.startswith('"') and value.endswith('"'):
        return json.loads(value)
    try:
        return int(value)
    except ValueError:
        try:
            return float(value)
        except ValueError:
            return value


def read_tfvars(path: Path) -> dict[str, object]:
    values: dict[str, object] = {}
    for line_number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), start=1):
        stripped = line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        match = ASSIGNMENT_RE.match(line)
        if match:
            values[match.group(1)] = parse_scalar(match.group(2))
        elif any(key in line for key in ("enable_github_actions_ci", "github_owner", "github_ci_repository", "github_ci_branch")):
            raise ValueError(f"{path}:{line_number}: CI 蹂???뺤떇???댁꽍?????놁뒿?덈떎: {line}")
    return values


def fail(message: str, errors: list[str]) -> None:
    errors.append(message)
    print(f"[ERROR] {message}", file=sys.stderr)


def main() -> int:
    parser = argparse.ArgumentParser(description="tf-k8s-ci CI ?ㅼ젙 ?ъ쟾 ?먭?")
    parser.add_argument("--root", type=Path, default=None, help="?꾨줈?앺듃 猷⑦듃 寃쎈줈")
    parser.add_argument("--repo", default=None, help="寃?ы븷 GitHub ??μ냼 OWNER/REPO")
    args = parser.parse_args()

    root = args.root.resolve() if args.root else Path(__file__).resolve().parents[2]
    tfvars_path = root / "infra" / "terraform.tfvars"
    errors: list[str] = []

    required_files = [
        ".github/workflows/ci.yml",
        ".github/dependabot.yml",
        "infra/github-actions-ci.tf",
        "infra/ecr.tf",
        "apps/web/Dockerfile",
        "apps/was/Dockerfile",
        "setup-ci.sh",
        "setup-ci.bat",
        "validate-ci.sh",
        "validate-ci.bat",
        "scripts/ci/linux/setup-all.sh",
        "scripts/ci/linux/configure-github-variables.sh",
        "scripts/ci/linux/validate.sh",
        "scripts/ci/linux/verify-github.sh",
        "scripts/ci/windows/setup-all.bat",
        "scripts/ci/windows/configure-github-variables.bat",
        "scripts/ci/windows/validate.bat",
        "scripts/ci/windows/verify-github.bat",
    ]

    for relative_path in required_files:
        if not (root / relative_path).is_file():
            fail(f"?꾩닔 CI ?뚯씪???놁뒿?덈떎: {relative_path}", errors)

    workflow_path = root / ".github" / "workflows" / "ci.yml"
    if workflow_path.is_file():
        workflow_text = workflow_path.read_text(encoding="utf-8")
        workflow_markers = {
            "?대룞??濡쒖뺄 寃利??ㅽ겕由쏀듃 ?몄텧": "bash scripts/ci/linux/validate.sh",
            "OIDC Token 沅뚰븳": "id-token: write",
            "AWS OIDC ?몄쬆 Action": "aws-actions/configure-aws-credentials@",
            "Amazon ECR 濡쒓렇??Action": "aws-actions/amazon-ecr-login@",
            "Docker Build/Push Action": "docker/build-push-action@",
            "WEB/WAS Matrix": "app: [web, was]",
        }
        for description, marker in workflow_markers.items():
            if marker not in workflow_text:
                fail(f"ci.yml?먯꽌 ?꾩닔 CI ?④퀎媛 ?꾨씫?섏뿀?듬땲?? {description}", errors)

    ci_terraform_path = root / "infra" / "github-actions-ci.tf"
    if ci_terraform_path.is_file():
        ci_terraform_text = ci_terraform_path.read_text(encoding="utf-8")
        terraform_markers = {
            "GitHub OIDC Provider": 'resource "aws_iam_openid_connect_provider" "github_actions"',
            "AssumeRoleWithWebIdentity ?좊ː ?뺤콉": "sts:AssumeRoleWithWebIdentity",
            "GitHub Actions CI IAM Role": 'resource "aws_iam_role" "github_actions_ci"',
            "ECR Push 沅뚰븳": "ecr:PutImage",
            "IAM Role ?뺤콉 ?곌껐": 'resource "aws_iam_role_policy" "github_actions_ci"',
        }
        for description, marker in terraform_markers.items():
            if marker not in ci_terraform_text:
                fail(f"github-actions-ci.tf?먯꽌 ?꾩닔 援ъ꽦???꾨씫?섏뿀?듬땲?? {description}", errors)

    if not tfvars_path.is_file():
        fail("infra/terraform.tfvars ?뚯씪???놁뒿?덈떎.", errors)
        return 1

    try:
        values = read_tfvars(tfvars_path)
    except (OSError, ValueError) as exc:
        fail(str(exc), errors)
        return 1

    enabled = values.get("enable_github_actions_ci")
    owner = str(values.get("github_owner", "")).strip()
    repository = str(values.get("github_ci_repository", "")).strip()
    branch = str(values.get("github_ci_branch", "")).strip()

    if enabled is not True:
        fail("enable_github_actions_ci = true濡??ㅼ젙?댁빞 CI Role怨??뺤콉???앹꽦?⑸땲??", errors)

    if not owner:
        fail("github_owner 媛믪씠 鍮꾩뼱 ?덉뒿?덈떎.", errors)
    elif owner.upper() in PLACEHOLDERS or "YOUR_" in owner.upper():
        fail("github_owner瑜??ㅼ젣 GitHub ?ъ슜?먮챸 ?먮뒗 Organization紐낆쑝濡?蹂寃쏀븯?몄슂.", errors)
    elif not re.fullmatch(r"[A-Za-z0-9](?:[A-Za-z0-9-]{0,38})", owner):
        fail(f"github_owner ?뺤떇???щ컮瑜댁? ?딆뒿?덈떎: {owner}", errors)

    if not repository:
        fail("github_ci_repository 媛믪씠 鍮꾩뼱 ?덉뒿?덈떎.", errors)
    elif not re.fullmatch(r"[A-Za-z0-9._-]+", repository):
        fail(f"github_ci_repository ?뺤떇???щ컮瑜댁? ?딆뒿?덈떎: {repository}", errors)

    if not branch:
        fail("github_ci_branch 媛믪씠 鍮꾩뼱 ?덉뒿?덈떎.", errors)
    elif any(part in branch for part in (" ", "..", "~", "^", ":", "?", "*", "[", "\\")):
        fail(f"github_ci_branch ?뺤떇???щ컮瑜댁? ?딆뒿?덈떎: {branch}", errors)

    configured_repo = f"{owner}/{repository}" if owner and repository else ""
    if args.repo and configured_repo and args.repo.lower() != configured_repo.lower():
        fail(
            f"紐낅졊 ?몄옄 ??μ냼({args.repo})? terraform.tfvars ??μ냼({configured_repo})媛 ?ㅻ쫭?덈떎.",
            errors,
        )

    if errors:
        print(f"\nCI ?ъ쟾 ?먭? ?ㅽ뙣: {len(errors)}媛???ぉ???섏젙?댁빞 ?⑸땲??", file=sys.stderr)
        return 1

    print("[OK] GitHub Actions Workflow: .github/workflows/ci.yml")
    print("[OK] GitHub OIDC/IAM Terraform: infra/github-actions-ci.tf")
    print("[OK] WEB/WAS Docker Build ????뺤씤")
    print(f"[OK] CI ?덉슜 ??μ냼: {configured_repo}")
    print(f"[OK] CI ?덉슜 釉뚮옖移? {branch}")
    print("CI ?ъ쟾 ?ㅼ젙 ?먭? ?꾨즺")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
