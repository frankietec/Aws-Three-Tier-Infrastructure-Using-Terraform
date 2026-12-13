# CSI-backed gp3 storage class.
# The AWS EBS CSI add-on must already be installed in the EKS cluster.

resource "kubernetes_storage_class_v1" "ebs_gp3" {
  metadata {
    name = "gp3"
  }

  storage_provisioner    = "ebs.csi.aws.com"
  reclaim_policy         = "Delete"
  volume_binding_mode    = "WaitForFirstConsumer"
  allow_volume_expansion = true

  parameters = {
    type      = "gp3"
    fsType    = "ext4"
    encrypted = "true"
  }
}
