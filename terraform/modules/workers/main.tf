locals {
  use_profile = length(var.iam_instance_profile_name) > 0
}

resource "aws_instance" "worker" {
  for_each               = var.students
  ami                    = var.ami_id
  instance_type          = var.instance_type
  subnet_id              = var.student_privates[each.key][0] # put in private-a
  vpc_security_group_ids = [var.worker_sg_ids[each.key]]
  iam_instance_profile   = local.use_profile ? var.iam_instance_profile_name : null
  key_name               = var.key_name

  tags = merge(var.tags, {
    Name       = "cribl-${var.cohort_id}-${each.key}-worker"
    student_id = each.key
    role       = "worker"
  })
}

