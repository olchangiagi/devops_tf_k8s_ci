# 목표
- CI Workflow 구성
    ```
        # 소스 변경 -> Push -> GitActions -> 이미지 생성 -> 임시 인증(OIDC) -> ECR 업데이트
        # 최초 1회 인프라 구성(Terraform) -> 변경시 반영됨
        devops_tf_k8s_ci -> Github Actions -> Aws ECR
    ```