resource "kubernetes_secret_v1" "rds_credentials" {
  metadata {
    name      = "rds-credentials"
    namespace = "default"
  }

  data = {
    database_url = "postgresql://${urlencode(data.terraform_remote_state.foundation.outputs.rds_connection.username)}:${urlencode(data.terraform_remote_state.foundation.outputs.rds_connection.password)}@${data.terraform_remote_state.foundation.outputs.rds_connection.host}:${data.terraform_remote_state.foundation.outputs.rds_connection.port}/${data.terraform_remote_state.foundation.outputs.rds_connection.dbname}?sslmode=require"
  }

  type = "Opaque"
}
