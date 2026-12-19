
module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "19.15.1"

  # Cluster identity
  cluster_name                            = "${var.project_name}-${var.environment}-cluster"
  cluster_version                         = "1.35"
  cluster_endpoint_public_access          = true
  cluster_endpoint_public_access_cidrs    = ["49.226.243.84/32"]
  enable_irsa                             = true

  # Networking
  vpc_id                   = module.vpc.vpc_id
  subnet_ids               = module.vpc.private_subnets
  control_plane_subnet_ids = module.vpc.intra_subnets

  # Security Group Rules
  # Allow node-to-node and pod-to-pod traffic within the VPC
  node_security_group_additional_rules = {
    ingress_cluster_cni = {
      description = "Allow all intra-cluster node and pod traffic across VPC subnets"
      protocol    = "-1"
      from_port   = 0
      to_port     = 0
      type        = "ingress"
      cidr_blocks = [module.vpc.vpc_cidr_block]
    }
  }

  # Core EKS Add-ons
  cluster_addons = {
    coredns    = { most_recent = true }
    kube-proxy = { most_recent = true }
    vpc-cni    = { most_recent = true }
  }

  # Avoid managing aws-auth ConfigMap through the Kubernetes provider
  manage_aws_auth_configmap = false
  create_aws_auth_configmap = false

  # EKS Managed Node Groups
  eks_managed_node_groups = var.eks_node_groups

  # Resource Tags
  tags = {
    Project = var.project_name
    Env     = var.environment
  }
}
