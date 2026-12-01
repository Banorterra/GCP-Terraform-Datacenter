# Filestore (optional, var.enable_filestore): an NFS share the VMs of the MIG (or GKE pods) mount as a disk.
#   - connect_mode PRIVATE_SERVICE_ACCESS: in a Shared VPC Filestore must take its IP from the PSA range that the
#     stage 3 spoke reserved (the same range as Cloud SQL and Memorystore), so nothing new is peered here.
#   - BASIC_HDD, 1 TiB: the smallest and cheapest tier (about 160 USD/month), zonal. Only prod turns it on, and
#     the sandbox destroys stage 5 after each test.
#   - No CMEK: the BASIC tiers do not support customer-managed keys; at rest it uses Google-managed encryption.
#
# To test it from a VM of the MIG (IAP SSH): sudo mount <ip>:/share /mnt && df -h /mnt

resource "google_filestore_instance" "app" {
  count = var.enable_filestore ? 1 : 0

  project  = var.project_id
  name     = "${local.name}-nfs"
  location = local.zone
  tier     = "BASIC_HDD"

  file_shares {
    name        = "share"
    capacity_gb = var.filestore_capacity_gb
  }

  networks {
    network           = local.network_path
    modes             = ["MODE_IPV4"]
    connect_mode      = "PRIVATE_SERVICE_ACCESS"
    reserved_ip_range = var.psa_range_name
  }

  labels = merge(var.labels, { app = var.app })
}
