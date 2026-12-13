# NGINX Ingress LoadBalancer service

data "kubernetes_service_v1" "nginx_ingress" {
  metadata {
    name      = "nginx-ingress-${var.environment}-ingress-nginx-controller"
    namespace = "ingress-nginx"
  }

  depends_on = [helm_release.nginx_ingress]
}

# AWS regional ELB hosted zone ID

data "aws_lb_hosted_zone_id" "nginx_ingress" {
  load_balancer_type = "application"
}

locals {
  ingress_hostname = data.kubernetes_service_v1.nginx_ingress.status[0].load_balancer[0].ingress[0].hostname
  route53_zone_id  = data.terraform_remote_state.foundation.outputs.route53_zone_id
}

# Root domain

resource "aws_route53_record" "root" {
  zone_id = local.route53_zone_id
  name    = var.domain_name
  type    = "A"

  alias {
    name                   = local.ingress_hostname
    zone_id                = data.aws_lb_hosted_zone_id.nginx_ingress.id
    evaluate_target_health = true
  }
}

# API subdomain

resource "aws_route53_record" "api" {
  zone_id = local.route53_zone_id
  name    = "api.${var.domain_name}"
  type    = "CNAME"
  ttl     = 300
  records = [local.ingress_hostname]
}

# ArgoCD subdomain

resource "aws_route53_record" "argocd" {
  zone_id = local.route53_zone_id
  name    = "argocd.${var.domain_name}"
  type    = "CNAME"
  ttl     = 300
  records = [local.ingress_hostname]
}

# Grafana subdomain

resource "aws_route53_record" "grafana" {
  zone_id = local.route53_zone_id
  name    = "grafana.${var.domain_name}"
  type    = "CNAME"
  ttl     = 300
  records = [local.ingress_hostname]

  depends_on = [helm_release.kube_prometheus_stack]
}
