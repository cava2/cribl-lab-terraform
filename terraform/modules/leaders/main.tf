# Render per-student user data with that student's EFS DNS
data "template_file" "ud" {
  for_each = var.students
  template = file("${path.module}/leader_user_data.sh")
  vars     = { efs_dns = var.efs_dns[each.key] }
}

# Leader A (AZ a)
resource "aws_instance" "leader_a" {
  for_each               = var.students
  ami                    = var.ami_id
  instance_type          = var.instance_type
  subnet_id              = var.student_privates[each.key][0]
  vpc_security_group_ids = [var.leaders_sg_ids[each.key]]
  iam_instance_profile   = var.iam_instance_profile_name
  user_data              = data.template_file.ud[each.key].rendered
  key_name               = var.key_name

  tags = merge(var.tags, {
    Name       = "cribl-${var.cohort_id}-${each.key}-leader-a"
    student_id = each.key
    role       = "leader"
  })
}

# Leader B (AZ b)
resource "aws_instance" "leader_b" {
  for_each               = var.students
  ami                    = var.ami_id
  instance_type          = var.instance_type
  subnet_id              = var.student_privates[each.key][1]
  vpc_security_group_ids = [var.leaders_sg_ids[each.key]]
  iam_instance_profile   = var.iam_instance_profile_name
  user_data              = data.template_file.ud[each.key].rendered
  key_name               = var.key_name

  tags = merge(var.tags, {
    Name       = "cribl-${var.cohort_id}-${each.key}-leader-b"
    student_id = each.key
    role       = "leader"
  })
}

