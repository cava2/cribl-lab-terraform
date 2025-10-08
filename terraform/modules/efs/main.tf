#################################
# EFS per student
#################################
resource "aws_efs_file_system" "this" {
  for_each = var.students

  encrypted        = true
  performance_mode = "generalPurpose"

  lifecycle_policy {
    transition_to_ia = "AFTER_7_DAYS"
  }

  tags = merge(var.tags, {
    Name       = "cribl-${var.cohort_id}-${each.key}-efs"
    role       = "efs"
    student_id = each.key
  })
}

# Build a flat list of {key, sid, subnet} then a map keyed by "sid-idx"
locals {
  mt_list = flatten([
    for sid, subnets in var.student_privates : [
      for idx, sn in subnets : {
        key    = "${sid}-${idx}"
        sid    = sid
        subnet = sn
      }
    ]
  ])

  mt_map = {
    for o in local.mt_list :
    o.key => {
      sid    = o.sid
      subnet = o.subnet
    }
  }
}

# One mount target per private subnet (so 2 per student: a & b)
resource "aws_efs_mount_target" "mt" {
  for_each        = local.mt_map
  file_system_id  = aws_efs_file_system.this[each.value.sid].id
  subnet_id       = each.value.subnet
  security_groups = [var.efs_sg_ids[each.value.sid]]
}