locals {
  cohort_id = var.cohort_id != "" ? var.cohort_id : terraform.workspace

  common_tags = {
    project   = "cribl-lab"
    env       = "dev"
    cohort_id = local.cohort_id
  }
}
