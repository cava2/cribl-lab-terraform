# Cribl Lab Terraform Environment Setup Guide
# Overview

This repository provisions isolated lab environments (“cohorts”) for Cribl Stream hands-on exercises using Terraform and AWS.
Each cohort contains:

* 1× shared VPC, NAT, and Internet Gateway

* 1× HAProxy jump box in a public subnet

* 2× Leader EC2s in private subnets (with shared EFS)

* 1× Worker EC2 in private subnet

* Security groups, IAM roles, and all networking included.

# What you’ll need 

AWS account

IAM user/role with permissions

Terraform (v1.6+) – https://developer.hashicorp.com/terraform/downloads

AWS CLI – https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html

You’ll need Elastic IP quota ≥ (#students + 1) per cohort (one for NAT + one per HAProxy).
# 1. Clone the repo
## 1.1 Clone via SSH:

`git@gitlab.softwareinstitute.com:observability/salt-internal-project-1/cribl_lab.git`

# 2. Install Local Tooling

Install:

* **Terraform CLI**
* **AWS CLI**

Configure AWS CLI:

`aws configure`

Enter:

```aiignore
AWS Access Key ID [None]: ****

AWS Secret Access Key [None]: ****

Default region name [None]: eu-west-2

Default output format [None]: json
```

# 3. Folder Structure
```aiignore
terraform/
├── envs/
│   └── dev/
│       ├── main.tf
│       ├── backend.tf
│       ├── variables.tf
│       ├── outputs.tf
│       ├── dev.tfvars
│       └── keys.tf
├── modules/
│   ├── network/
│   ├── security/
│   ├── iam/
│   ├── efs/
│   ├── leaders/
│   ├── haproxy-lite/
│   └── workers/
└── bootstrap/
.gitlab-ci.yml
README.md
SETUP.md
VALIDATION.md  
```

# 4. Bootstrap: S3 Backend + IAM Policy
## 4.1 Create S3 Bucket

Create S3 bucket for Terraform remote state:

Bucket name: `cribl-lab-tf-state`

Region: `eu-west-2`

Versioning: Enabled.

## 4.2 Create IAM Policy

Attach this policy to your Terraform user and GitLab runner role:

```aiignore
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "ListStatePrefix",
      "Effect": "Allow",
      "Action": "s3:ListBucket",
      "Resource": "arn:aws:s3:::cribl-lab-tf-state",
      "Condition": {
        "StringLike": {
          "s3:prefix": [
            "cohorts/*"
          ]
        }
      }
    },
    {
      "Sid": "ReadWriteState",
      "Effect": "Allow",
      "Action": ["s3:GetObject", "s3:PutObject"],
      "Resource": "arn:aws:s3:::cribl-lab-tf-state/cohorts/*/state.tfstate"
    },
    {
      "Sid": "ReadWriteDeleteLockfile",
      "Effect": "Allow",
      "Action": ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"],
      "Resource": "arn:aws:s3:::cribl-lab-tf-state/cohorts/*/state.tfstate.tflock"
    }
  ]
}

```

## 4.3 Configure Backend

In terraform/envs/dev/backend.tf:

```aiignore
terraform {
  backend "s3" {
    bucket                  = "cribl-lab-tf-state"
    key                     = "cohorts/default/terraform.tfstate"
    region                  = "eu-west-2"
    use_lockfile            = true
    workspace_key_prefix    = "cohorts"   
  }
}
```
Then run the following commands in the terminal:
`cd terraform/envs/dev`

`terraform init -reconfigure`

# 5. IAM, Security, and Compute Modules

| Module            | Purpose                               |
| ----------------- | ------------------------------------- |
| **iam/**          | EC2 SSM role + instance profile       |
| **security/**     | SGs and inter-component rules         |
| **efs/**          | EFS per student + mount targets       |
| **leaders/**      | 2x EC2s (private) mounting EFS        |
| **haproxy-lite/** | Public EC2 w/ EIP + optional keypair  |
| **workers/**      | 1x EC2 (private) connected to leaders |


# 6. Define your cohort + students 

## Variable Example

Create a tfvars file per cohort. Examples are in the repo.

`dev.cohort-01.tfvars`

```aiignore
region    = "eu-west-2"
cohort_id = "cohort-01"
vpc_cidr  = "10.42.0.0/16"

# Who can hit the HAProxy UI (port 9000)
user_cidrs = ["0.0.0.0/0"]   # open to internet (training)
# Who can SSH to HAProxy (port 22)
ssh_cidrs  = ["0.0.0.0/0"]   # training convenience

# Students (initials => position index for CIDR planning)
students = {
  "ma" = { name = "Mahir Khan",   index = 1 }
  "al" = { name = "Albert Lane",  index = 2 }
}

```

# 7.  Workspaces

Workspaces keep each cohort’s state isolated inside the same S3 bucket.
```aiignore
terraform workspace new cohort-01      # first time
terraform workspace select cohort-01   # thereafter
```
The state file will live under: s3://cribl-lab-tf-state/cohorts/cohort-01/terraform.tfstate

# 8. Plan and Apply

```aiignore
terraform validate
terraform plan  -var-file="dev.cohort-01.tfvars"
terraform apply -var-file="dev.cohort-01.tfvars"

```

```aiignore
Expected outputs include:

haproxy_eip_ips – public EIP per student

haproxy_public_ips – public IP per HAProxy

leaders_ips – private IPs (2 per student)

worker_private_ips – private IP per worker

efs_dns_per_student – EFS DNS name per student

student_summary – a handy per-student bundle of the above
```
```aiignore
What gets created

VPC: cribl-${cohort_id}-vpc

Subnets: per student (1 public in AZ-a, 2 private in AZ-a/-b)

Route tables: public+private, NAT route for private subnets

EIP: 1 per HAProxy, plus one for the NAT gateway

Security groups:

HAProxy: UI 9000/tcp from user_cidrs; SSH 22/tcp from ssh_cidrs

Leaders: allow from HAProxy 9000/tcp & 4200/tcp, SSH from HAProxy, NFS to EFS

Worker: allow to HAProxy 4200/tcp, SSH from HAProxy

EFS: allow NFS 2049/tcp from Leaders

EC2:

1× HAProxy per student (public subnet, EIP attached, SSM profile)

2× Leaders per student (private subnets, SSM profile, mounts EFS at /opt/cribl-efs)

1× Worker per student (private subnet, SSM profile)

SSH Key (shared for all HAProxy instances, created once):

cribl-haproxy-key.pem generated locally and uploaded as aws_key_pair
```

# 9. Destroy (cleanup)

Always confirm you are in the correct workspace before you destroy.

```aiignore
terraform workspace select cohort-01
terraform destroy -var-file="dev.cohort-01.tfvars"
```
The above command removes all lab resources for the workspace (EC2, VPC, SGs, EFS, NAT, EIPs, etc.).

The S3 state bucket remains.
If retiring completely, delete the bucket manually.

Delete a workspace (after destroy):
```aiignore
terraform workspace select default
terraform workspace delete cohort-01
```

# 10. CI/CD Setup
## 10.1 GitLab CI/CD Variables

Add these in Settings → CI/CD → Variables:

```aiignore
AWS_ACCESS_KEY_ID:	your key	
AWS_SECRET_ACCESS_KEY:	your secret	
AWS_DEFAULT_REGION:	eu-west-2	
```



## 10.2 .gitlab-ci.yml
```aiignore
stages:
  - validate
  - plan
  - apply
  - destroy

variables:
  TF_ROOT: "terraform/envs/dev"
  TF_WORKSPACE: "cohort-01"       # Default, override in GitLab CI/CD variables
  TF_VARS_FILE: "dev.cohort-01.tfvars"  # Match workspace name

before_script:
  - cd $TF_ROOT
  - terraform --version
  - terraform init -input=false -reconfigure
  # Ensure the correct workspace exists/selected
  - terraform workspace list | grep -q "$TF_WORKSPACE" || terraform workspace new "$TF_WORKSPACE"
  - terraform workspace select "$TF_WORKSPACE"

validate:
  stage: validate
  script:
    - terraform fmt -check
    - terraform validate
  rules:
    - when: always

plan:
  stage: plan
  script:
    - terraform plan -var-file="$TF_VARS_FILE" -out=tfplan
  artifacts:
    paths:
      - terraform/envs/dev/tfplan
  rules:
    - when: manual

apply:
  stage: apply
  script:
    - terraform apply -auto-approve -var-file="$TF_VARS_FILE"
  rules:
    - when: manual

destroy:
  stage: destroy
  script:
    - terraform destroy -auto-approve -var-file="$TF_VARS_FILE"
  rules:
    - when: manual

```
## How to Use

You can now deploy or destroy a specific cohort directly in GitLab by changing the variables under:

Settings → CI/CD → Variables

Add these per environment:

| Variable | Example | Description |
|----------|---------|-------------|
|       TF_WORKSPACE   |  cohort-02       |       Selects Terraform workspace      |
|     TF_VARS_FILE        |     dev.cohort-02.tfvars    |      Corresponds to that workspace’s tfvars       |

Then in the GitLab Pipeline UI, you’ll see jobs like:

`validate | plan | apply | destroy`

You can trigger, for example, “apply” manually to deploy only cohort-02.



That way, each pipeline automatically deploys into its own isolated workspace under:

`s3://cribl-lab-tf-state/cohorts/<cohort_id>/state.tfstate`
