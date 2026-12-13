# AWS foundation outputs

# EKS

output "eks_cluster_name" {
  description = "EKS cluster name"
  value       = module.eks.cluster_id
}

output "eks_cluster_endpoint" {
  description = "EKS API endpoint"
  value       = module.eks.cluster_endpoint
}

output "eks_oidc_provider_arn" {
  description = "EKS OIDC provider ARN used by EBS CSI IRSA"
  value       = module.eks.oidc_provider_arn
}

output "eks_oidc_issuer_url" {
  description = "EKS OIDC issuer URL"
  value       = module.eks.cluster_oidc_issuer_url
}

# RDS

output "rds_endpoint" {
  description = "RDS endpoint for connecting applications"
  value       = aws_db_instance.postgres.endpoint
}

output "rds_port" {
  description = "RDS port"
  value       = aws_db_instance.postgres.port
}

output "rds_connection" {
  description = "Sensitive PostgreSQL connection details for the Kubernetes root"

  value = {
    username = var.rds_username
    password = var.rds_password
    host     = aws_db_instance.postgres.address
    port     = aws_db_instance.postgres.port
    dbname   = var.rds_dbname
  }

  sensitive = true
}

# Route 53

output "route53_nameservers" {
  description = "Route 53 hosted zone nameservers"
  value       = aws_route53_zone.r53_zone.name_servers
}

output "route53_zone_id" {
  description = "Route 53 hosted zone ID for the application domain"
  value       = aws_route53_zone.r53_zone.zone_id
}

# ECR

output "frontend_ecr_url" {
  value = aws_ecr_repository.frontend.repository_url
}

output "backend_ecr_url" {
  value = aws_ecr_repository.backend.repository_url
}
