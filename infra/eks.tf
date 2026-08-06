resource "aws_eks_cluster" "main" {
  name     = local.cluster_name
  role_arn = aws_iam_role.eks_cluster.arn
  version  = var.kubernetes_version

  # Auto Mode??湲곗〈 VPC CNI/CoreDNS/kube-proxy Add-on??吏곸젒 遺?몄뒪?몃옪?섏? ?딅뒗??
  bootstrap_self_managed_addons = false

  access_config {
    authentication_mode                         = "API"
    bootstrap_cluster_creator_admin_permissions = true
  }

  # AWS 愿由ы삎 Karpenter 湲곕컲 NodePool???ъ슜?쒕떎.
  compute_config {
    enabled       = true
    node_pools    = ["general-purpose", "system"]
    node_role_arn = aws_iam_role.eks_auto_node.arn
  }

  kubernetes_network_config {
    service_ipv4_cidr = "172.20.0.0/16"

    # AWS Load Balancer Controller瑜?吏곸젒 ?ㅼ튂?섏? ?딄퀬 Auto Mode媛 ALB/NLB瑜?愿由ы븳??
    elastic_load_balancing {
      enabled = true
    }
  }

  # EBS CSI Driver瑜?吏곸젒 ?ㅼ튂?섏? ?딄퀬 Auto Mode??釉붾줉 ?ㅽ넗由ъ? 湲곕뒫???ъ슜?쒕떎.
  storage_config {
    block_storage {
      enabled = true
    }
  }

  vpc_config {
    # EKS Control Plane ENI? 湲곕낯 Auto Mode NodeClass??Private App Subnet???ъ슜?쒕떎.
    subnet_ids = values(aws_subnet.app)[*].id

    endpoint_private_access = true
    endpoint_public_access  = true
    public_access_cidrs     = var.cluster_endpoint_public_access_cidrs
  }

  enabled_cluster_log_types = [
    "api",
    "audit",
    "authenticator",
    "controllerManager",
    "scheduler"
  ]

  tags = {
    Name = local.cluster_name
  }

  depends_on = [
    aws_iam_role_policy_attachment.eks_cluster,
    aws_iam_role_policy_attachment.eks_auto_node,
    aws_route_table_association.app,
    aws_cloudwatch_log_group.eks
  ]
}

# HPA媛 CPU/硫붾え由?吏?쒕? ?ъ슜?????덈룄濡?Metrics Server 而ㅻ??덊떚 Add-on留?異붽??쒕떎.
resource "aws_eks_addon" "metrics_server" {
  cluster_name = aws_eks_cluster.main.name
  addon_name   = "metrics-server"

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  tags = {
    Name = "${local.cluster_name}-metrics-server"
  }
}

resource "aws_eks_access_entry" "admin" {
  for_each = var.additional_admin_role_arns

  cluster_name  = aws_eks_cluster.main.name
  principal_arn = each.value
  type          = "STANDARD"
}

resource "aws_eks_access_policy_association" "admin" {
  for_each = var.additional_admin_role_arns

  cluster_name  = aws_eks_cluster.main.name
  principal_arn = each.value
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type = "cluster"
  }

  depends_on = [aws_eks_access_entry.admin]
}
