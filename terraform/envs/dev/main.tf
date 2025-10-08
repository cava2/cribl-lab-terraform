# --- Cohort network (VPC + shared IGW/NAT + per-student subnets) ---
module "network" {
  source    = "../../modules/network"
  region    = var.region
  vpc_cidr  = var.vpc_cidr
  tags      = local.common_tags
  students  = var.students
  cohort_id = local.cohort_id
}

module "iam" {
  source    = "../../modules/iam"
  cohort_id = local.cohort_id
  tags      = local.common_tags
}


module "security" {
  source     = "../../modules/security"
  region     = var.region
  cohort_id  = local.cohort_id
  tags       = local.common_tags
  vpc_id     = module.network.vpc_id
  students   = var.students
  user_cidrs = var.user_cidrs
  ssh_cidrs  = var.ssh_cidrs
}

# --- EFS (1 per student + 2 mount targets in student private subnets) ---
module "efs" {
  source           = "../../modules/efs"
  region           = var.region
  students         = var.students
  student_privates = module.network.student_private_subnets # map: student => [a,b]
  efs_sg_ids       = module.security.efs_sg_ids             # from security module
  tags             = local.common_tags
  cohort_id        = local.cohort_id
}


# Choose an x86_64 Amazon Linux 2023 AMI
data "aws_ssm_parameter" "al2023_amd64" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-6.1-x86_64"
}

# --- Leaders (2 per student; mount student's EFS) ---
module "leaders" {
  source                    = "../../modules/leaders"
  students                  = var.students
  student_privates          = module.network.student_private_subnets
  leaders_sg_ids            = module.security.leaders_sg_ids
  iam_instance_profile_name = module.iam.instance_profile_name
  ami_id                    = data.aws_ssm_parameter.al2023_amd64.value
  efs_dns                   = module.efs.efs_dns
  tags                      = local.common_tags
  region                    = var.region
  cohort_id                 = local.cohort_id
  key_name                  = aws_key_pair.haproxy_key.key_name
}

#Allocate an EIP per student's HAProxy
resource "aws_eip" "haproxy" {
  for_each = var.students
  domain   = "vpc"
  tags = merge(local.common_tags, {
    Name       = "cribl-${each.key}-haproxy-eip"
    student_id = each.key
  })
}

# Associate each EIP to the student's HAProxy instance
resource "aws_eip_association" "haproxy" {
  for_each      = var.students
  allocation_id = aws_eip.haproxy[each.key].id
  instance_id   = module.haproxy_lite.haproxy_instance_ids[each.key]
}

# --- HAProxy (1 per student; public subnet; forwards 9000 & 4200 to leaders) ---
module "haproxy_lite" {
  source                    = "../../modules/haproxy-lite"
  students                  = var.students
  student_publics           = module.network.student_public_subnets
  haproxy_sg_ids            = module.security.haproxy_sg_ids
  ami_id                    = data.aws_ssm_parameter.al2023_amd64.value
  instance_type             = "t3.small"
  iam_instance_profile_name = module.iam.instance_profile_name  # keep for SSM
  key_name                  = aws_key_pair.haproxy_key.key_name # from keys.tf
  tags                      = local.common_tags
  region                    = var.region
  cohort_id                 = local.cohort_id
}

# --- Worker (1 per student) ---
module "workers" {
  source                    = "../../modules/workers"
  students                  = var.students
  student_privates          = module.network.student_private_subnets
  worker_sg_ids             = module.security.worker_sg_ids
  ami_id                    = data.aws_ssm_parameter.al2023_amd64.value
  iam_instance_profile_name = module.iam.instance_profile_name # enables SSM
  tags                      = local.common_tags
  region                    = var.region
  cohort_id                 = local.cohort_id
  key_name                  = aws_key_pair.haproxy_key.key_name
}
