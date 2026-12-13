variable "aws_region" {
  description = "AWS region hosting the EKS cluster"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name"
  type        = string
  default     = "portal-app"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "dev"
}

variable "eks_cluster_name" {
  description = "Name of the existing EKS cluster"
  type        = string
  default     = "portal-app-dev-cluster"
}

variable "domain_name" {
  description = "Application domain name"
  type        = string
  default     = "fkvr.xyz"
}
