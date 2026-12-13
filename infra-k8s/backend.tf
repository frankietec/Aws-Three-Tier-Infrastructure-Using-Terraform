terraform {
  required_version = ">= 1.5.0"

  backend "s3" {
    bucket       = "terraforminfrastructure101"
    key          = "employee-management-api/kubernetes/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
