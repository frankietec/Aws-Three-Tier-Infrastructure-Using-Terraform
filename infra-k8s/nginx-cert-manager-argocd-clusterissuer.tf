# -------------------------
# Local kubeconfig for kubectl commands
# -------------------------

resource "local_file" "kubeconfig" {
  filename = "${path.module}/kubeconfig"

  content = <<-EOF_KUBECONFIG
apiVersion: v1
kind: Config

clusters:
- name: eks
  cluster:
    server: ${data.aws_eks_cluster.this.endpoint}
    certificate-authority-data: ${data.aws_eks_cluster.this.certificate_authority[0].data}

contexts:
- name: eks
  context:
    cluster: eks
    user: eks

current-context: eks

users:
- name: eks
  user:
    exec:
      apiVersion: client.authentication.k8s.io/v1beta1
      command: aws
      args:
        - eks
        - get-token
        - --cluster-name
        - ${var.eks_cluster_name}
        - --region
        - ${var.aws_region}
EOF_KUBECONFIG
}

# -------------------------
# NGINX Ingress via Helm
# -------------------------

resource "helm_release" "nginx_ingress" {
  name             = "nginx-ingress-${var.environment}"
  repository       = "https://kubernetes.github.io/ingress-nginx"
  chart            = "ingress-nginx"
  version          = "4.12.0"
  namespace        = "ingress-nginx"
  create_namespace = true
  timeout          = 600
  wait             = true

  values = [
    file("${path.module}/nginx-values.yaml")
  ]

  depends_on = [local_file.kubeconfig]
}

# -------------------------
# Wait for NGINX admission webhook
# -------------------------

resource "null_resource" "wait_for_nginx_webhook" {
  triggers = {
    readiness_check_version = "3"
  }

  depends_on = [
    helm_release.nginx_ingress,
    local_file.kubeconfig
  ]

  provisioner "local-exec" {
    interpreter = ["bash", "-c"]

    environment = {
      KUBECONFIG = local_file.kubeconfig.filename
    }

    command = <<-EOT
      set -euo pipefail

      NAMESPACE="ingress-nginx"
      SECRET="nginx-ingress-${var.environment}-ingress-nginx-admission"
      SERVICE="nginx-ingress-${var.environment}-ingress-nginx-controller-admission"

      echo "Waiting for NGINX admission secret and webhook endpoint..."

      for attempt in $(seq 1 60); do
        if kubectl get secret "$SECRET" -n "$NAMESPACE" >/dev/null 2>&1; then
          ENDPOINTS=$(kubectl get endpoints "$SERVICE" \
            -n "$NAMESPACE" \
            -o jsonpath='{.subsets[*].addresses[*].ip}' 2>/dev/null || true)

          if [ -n "$ENDPOINTS" ]; then
            echo "NGINX admission webhook is ready: $ENDPOINTS"
            exit 0
          fi
        fi

        echo "Attempt $attempt/60: waiting..."
        sleep 5
      done

      echo "ERROR: NGINX admission webhook did not become ready."
      exit 1
    EOT
  }
}

# -------------------------
# Cert-Manager via Helm
# -------------------------

resource "helm_release" "cert_manager" {
  name             = "cert-manager-${var.environment}"
  repository       = "https://charts.jetstack.io"
  chart            = "cert-manager"
  version          = "1.14.5"
  namespace        = "cert-manager"
  create_namespace = true
  timeout          = 600
  wait             = true

  values = [
    file("${path.module}/cert-manager-values.yaml")
  ]

  depends_on = [local_file.kubeconfig]
}

# -------------------------
# Create ClusterIssuer
# -------------------------

resource "null_resource" "create_cluster_issuer" {
  triggers = {
    manifest_sha = filesha256("${path.module}/cluster-issuer.yaml")
  }

  depends_on = [
    helm_release.cert_manager,
    local_file.kubeconfig
  ]

  provisioner "local-exec" {
    interpreter = ["bash", "-c"]

    environment = {
      KUBECONFIG = local_file.kubeconfig.filename
    }

    command = "kubectl apply -f ${path.module}/cluster-issuer.yaml"
  }
}

# -------------------------
# ArgoCD via Helm
# -------------------------

resource "helm_release" "argocd" {
  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = "5.51.6"
  namespace        = "argocd"
  create_namespace = true
  timeout          = 600
  wait             = true

  values = [
    file("${path.module}/argocd-values.yaml")
  ]

  depends_on = [
    null_resource.wait_for_nginx_webhook,
    null_resource.create_cluster_issuer
  ]
}

# -------------------------
# kube-prometheus-stack via Helm
# -------------------------

resource "helm_release" "kube_prometheus_stack" {
  name             = "prometheus"
  repository       = "https://prometheus-community.github.io/helm-charts"
  chart            = "kube-prometheus-stack"
  version          = "70.4.1"
  namespace        = "monitoring"
  create_namespace = true
  timeout          = 900
  wait             = true
  atomic           = true

  values = [
    file("${path.module}/kube-prometheus-stack-values.yaml")
  ]

  set_sensitive = [
    {
      name  = "grafana.adminPassword"
      value = random_password.grafana_admin.result
    }
  ]

  depends_on = [
    helm_release.nginx_ingress,
    null_resource.create_cluster_issuer,
    kubernetes_storage_class_v1.ebs_gp3
  ]
}

# -------------------------
# Apply ArgoCD ingress
# -------------------------

resource "null_resource" "apply_argocd_ingress" {
  triggers = {
    manifest_sha = filesha256("${path.module}/argocd-ingress.yaml")
  }

  depends_on = [
    helm_release.argocd,
    helm_release.nginx_ingress,
    null_resource.create_cluster_issuer
  ]

  provisioner "local-exec" {
    interpreter = ["bash", "-c"]

    environment = {
      KUBECONFIG = local_file.kubeconfig.filename
    }

    command = "kubectl apply -f ${path.module}/argocd-ingress.yaml"
  }
}
