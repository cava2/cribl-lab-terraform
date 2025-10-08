locals {
  use_profile = length(var.iam_instance_profile_name) > 0
}

resource "aws_instance" "haproxy" {
  for_each                    = var.students
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = var.student_publics[each.key]
  vpc_security_group_ids      = [var.haproxy_sg_ids[each.key]]
  associate_public_ip_address = false

  # Optional SSM profile
  iam_instance_profile = local.use_profile ? var.iam_instance_profile_name : null

  # SSH key for you to access; students will install HAProxy manually
  key_name = var.key_name

  tags = merge(var.tags, {
    Name       = "cribl-${var.cohort_id}-${each.key}-haproxy"
    student_id = each.key
    role       = "haproxy"
  })
}
