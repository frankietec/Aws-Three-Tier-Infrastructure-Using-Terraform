# Public Route 53 hosted zone for the application domain.
# Kubernetes-dependent DNS records are managed in infra-k8s.

resource "aws_route53_zone" "r53_zone" {
  name = var.namecheap_domain

  tags = {
    Project = var.project_name
    Env     = var.environment
  }
}
