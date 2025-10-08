# HAProxy SG (per student)
resource "aws_security_group" "haproxy" {
  for_each    = var.students
  name        = "cribl-${var.cohort_id}-${each.key}-haproxy-sg"
  description = "HAProxy SG for ${each.key}"
  vpc_id      = var.vpc_id

  # UI from allowed users
  ingress {
    from_port   = 9000
    to_port     = 9000
    protocol    = "tcp"
    cidr_blocks = var.user_cidrs
    description = "UI 9000 from users"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, { Name = "cribl-${var.cohort_id}-${each.key}-haproxy-sg", student_id = each.key })
}

# Leaders SG (per student)
resource "aws_security_group" "leaders" {
  for_each    = var.students
  name        = "cribl-${var.cohort_id}-${each.key}-leaders-sg"
  description = "Leaders SG for ${each.key}"
  vpc_id      = var.vpc_id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, { Name = "cribl-${var.cohort_id}-${each.key}-leaders-sg", student_id = each.key })
}

# Worker SG (per student)
resource "aws_security_group" "worker" {
  for_each    = var.students
  name        = "cribl-${var.cohort_id}-${each.key}-worker-sg"
  description = "Worker SG for ${each.key}"
  vpc_id      = var.vpc_id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, { Name = "cribl-${var.cohort_id}-${each.key}-worker-sg", student_id = each.key })
}

# EFS SG (per student)
resource "aws_security_group" "efs" {
  for_each    = var.students
  name        = "cribl-${var.cohort_id}-${each.key}-efs-sg"
  description = "EFS SG for ${each.key}"
  vpc_id      = var.vpc_id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }


  tags = merge(var.tags, { Name = "cribl-${var.cohort_id}-${each.key}-efs-sg", student_id = each.key })
}

# Rules
resource "aws_security_group_rule" "leaders_from_haproxy_4200" {
  for_each                 = var.students
  type                     = "ingress"
  from_port                = 4200
  to_port                  = 4200
  protocol                 = "tcp"
  security_group_id        = aws_security_group.leaders[each.key].id
  source_security_group_id = aws_security_group.haproxy[each.key].id
  description              = "HAProxy to Leaders 4200"
}

resource "aws_security_group_rule" "leaders_from_haproxy_9000" {
  for_each                 = var.students
  type                     = "ingress"
  from_port                = 9000
  to_port                  = 9000
  protocol                 = "tcp"
  security_group_id        = aws_security_group.leaders[each.key].id
  source_security_group_id = aws_security_group.haproxy[each.key].id
  description              = "HAProxy to Leaders 9000"
}

resource "aws_security_group_rule" "haproxy_ssh" {
  for_each          = aws_security_group.haproxy
  type              = "ingress"
  from_port         = 22
  to_port           = 22
  protocol          = "tcp"
  cidr_blocks       = var.ssh_cidrs
  security_group_id = each.value.id
  description       = "SSH 22 to HAProxy (${each.key})"
}

resource "aws_security_group_rule" "leaders_ssh_from_haproxy" {
  for_each                 = var.students
  type                     = "ingress"
  from_port                = 22
  to_port                  = 22
  protocol                 = "tcp"
  security_group_id        = aws_security_group.leaders[each.key].id
  source_security_group_id = aws_security_group.haproxy[each.key].id
  description              = "SSH from HAProxy bastion"
}

resource "aws_security_group_rule" "worker_ssh_from_haproxy" {
  for_each                 = var.students
  type                     = "ingress"
  from_port                = 22
  to_port                  = 22
  protocol                 = "tcp"
  security_group_id        = aws_security_group.worker[each.key].id
  source_security_group_id = aws_security_group.haproxy[each.key].id
  description              = "SSH from HAProxy bastion"
}

resource "aws_security_group_rule" "efs_from_leaders_2049" {
  for_each                 = var.students
  type                     = "ingress"
  from_port                = 2049
  to_port                  = 2049
  protocol                 = "tcp"
  security_group_id        = aws_security_group.efs[each.key].id
  source_security_group_id = aws_security_group.leaders[each.key].id
  description              = "Leaders to EFS 2049"
}

resource "aws_security_group_rule" "haproxy_from_worker_4200" {
  for_each                 = var.students
  type                     = "ingress"
  from_port                = 4200
  to_port                  = 4200
  protocol                 = "tcp"
  security_group_id        = aws_security_group.haproxy[each.key].id
  source_security_group_id = aws_security_group.worker[each.key].id
  description              = "Worker to HAProxy 4200"
}