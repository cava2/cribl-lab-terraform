# Terraform GitLab CI/CD — How to Use

This project automates the deployment of the infrastructure needed to complete the Cribl Leader High Availability lab using Terraform and GitLab CI/CD.

## Start a lab
**1. Confirm variables**
- Go to GitLab → Settings → CI/CD → Variables.

Ensure the following exist (adjust values for each cohort):

- TF_WORKSPACE = your cohort name, e.g. cohort-01
- TF_VARS_FILE = matching tfvars file, e.g. dev.cohort-01.tfvars

Its good practice for each cohort to have their own dedicated workspace + tfvars pair.

**2. Edit TF_VARS_FILE with student details**.

Example: 
```
region   = "eu-west-2"
vpc_cidr = "10.42.0.0/16"

user_cidrs = ["0.0.0.0/0"]
ssh_cidrs  = ["0.0.0.0/0"]

students = {
  mk = { name = "Mahir Khan", index = 1 }
  al = { name = "Ali Trabelsi", index = 2 }
}
```
- Keys (mk, at) are short IDs (e.g., initials) that must be unique.
- index should be unique and sequential per cohort
- Add more students by adding more entries with unique keys and indices.
- Ensure TF_VARS_FILE points to this file (e.g., dev.cohort-01.tfvars).

**3. Run the Pipeline**

- **Build → Pipelines.**
- **New Pipeline**
- **Run Pipeline**

`Validate` will run automatically. If it passes, you may run `plan`, then `apply`, and the following manual stages. You can run `destroy` for the workspace at any time.

## One-Time SETUP
### Create S3 Bucket
Create S3 bucket for Terraform remote state:
- Bucket name: cribl-lab-tf-state
- Region: eu-west-2
- Versioning: Enabled.

This bucket stores Terraform state files under cohorts/{cohort.id}/terraform.tfstate.

## Pipeline Stages
1. **Validate**: Checks Terraform configuration for **errors** in syntax and providers.
    - Runs `terraform init -reconfigure`
 and `terraform validate`.
    - Reads: Code in $TF_ROOT, provider config, modules. 
    - Inputs: `TF_ROOT` and `TF_WORKSPACE` (created/selected if missing).
    - Produces: Pass/Fail status
    - **When to use**: After every commit and before any `plan/apply`.
2. **Plan**: Allows the user to preview any infrastructure changes that **will be made** when a spcific workspace and variable file is applied.
    - Runs: `terraform plan -var-file="$TF_VARS_FILE" -out=tfplan`.
    - Reads: Current remote state for `TF_WORKSPACE`, providers, modules, `TF_VARS_FILE`.
    - Inputs: `TF_WORKSPACE`, `TF_VARS_FILE`.
    - Produces: tfplan artifact at `$TF_ROOT/tfplan` stored by the job.
    - **When to use**: Before apply to see intended changes for the chosen workspace.
3.  **Apply**: Create or update infrastructure to match the configuration.
    - Runs: `terraform apply - auto-approve -var-file="$TF_VARS_FILE"`
    - Reads: Same as plan stage.
    - Inputs: `TF_WORKSPACE`, `TF_VARS_FILE`
    - Produces: Updated infrastructure; updated remote state; job logs.
    - **When to use**: After reviewing a plan or when changes are intended.
4. **Stop**:  Power down EC2 instances for the selected workspace
    - Runs: AWS CLI, discovers instances, selection is filtered by `tag: cohort_id` and `state=running`. Stops instances through `--instance-ids`.
    - Reads: EC2 instance inventory in `AWS_DEFAULT_REGION`.
    - Inputs: `AWS_DEFAULT_REGION`, `TF_WORKSPACE`.
    - Produces: Stops instances for a specific cohort.
    - **When to use**: When its required to temporarily stop instances. End of day.
5. **Start**: Power up EC2 instances previously stopped for the selected workspace.
    - Runs: AWS CLI, discovers instances with `tag:cohort_id=$TF_WORKSPACE` and `state=stopped`.
    - Reads: EC2 instance inventory in AWS_DEFAULT_REGION.  
    - Inputs: `AWS_DEFAULT_REGION`, `TF_WORKSPACE`.
    - Produces: Restarting instances for a specific cohort.
    - **When to use**: Start of day.
6. **Destroy**: Remove all Terraform-managed resources for the selected workspace.
    - Runs: `terraform destroy -auto-approve -var-file="$TF_VARS_FILE"`.
    - Reads: Current state for `TF_WORKSPACE`, variables, providers.
    - Inputs: `TF_WORKSPACE, TF_VARS_FILE`.
    - Produces: Removes resources, clears terraform state file.
    - Note: Always available to trigger manually; decoupled from earlier stages.
    - **When to use**: After a cohort/lab ends or when you need a clean reset.
