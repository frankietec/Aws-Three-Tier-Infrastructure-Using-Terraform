data "terraform_remote_state" "foundation" {
  backend = "s3"

  config = {
    bucket = "terraforminfrastructure101"
    key    = "employee-management-api/terraform.tfstate"
    region = "us-east-1"
  }
}
