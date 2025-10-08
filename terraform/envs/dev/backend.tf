terraform {
  backend "s3" {
    bucket               = "cribl-lab-tf-state"
    region               = "eu-west-2"
    key                  = "state.tfstate" # base filename only
    workspace_key_prefix = "cohorts"       # S3 PATH: cohorts/<workspace>/state.tfstate
    encrypt              = true
    use_lockfile         = true
  }
}
