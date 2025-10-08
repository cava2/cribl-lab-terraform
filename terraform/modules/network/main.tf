data "aws_availability_zones" "az" {
  state = "available"
}

############################
# VPC & IGW
############################
resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(
    var.tags,
    {
      Name = "cribl-lab-${var.cohort_id}-vpc"
    }
  )
}


resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.this.id
  tags = merge(var.tags, {
    Name = "cribl-${var.cohort_id}-igw"
    }
  )
}


############################################
# Shared public subnet (for NAT) in AZ-a
############################################
resource "aws_subnet" "cohort_public_a" {
  vpc_id                  = aws_vpc.this.id
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, 0)
  availability_zone       = data.aws_availability_zones.az.names[0]
  map_public_ip_on_launch = true
  tags                    = merge(var.tags, { Name = "cribl-${var.cohort_id}-public-a", Tier = "public" })
}

############################
# NAT (shared)
############################
resource "aws_eip" "nat" {
  domain = "vpc"
  tags   = merge(var.tags, { Name = "cribl-${var.cohort_id}-nat-eip" })
}

resource "aws_nat_gateway" "nat" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.cohort_public_a.id
  tags          = merge(var.tags, { Name = "cribl-${var.cohort_id}-nat" })
  depends_on    = [aws_internet_gateway.igw]
}

##########################
# Route tables
##########################
resource "aws_route_table" "rt_public" {
  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "cribl-${var.cohort_id}-rt-public" })
}


resource "aws_route" "public_default" {
  route_table_id         = aws_route_table.rt_public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.igw.id
}

resource "aws_route_table_association" "cohort_public_assoc" {
  route_table_id = aws_route_table.rt_public.id
  subnet_id      = aws_subnet.cohort_public_a.id
}

resource "aws_route_table" "rt_private" {
  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "cribl-${var.cohort_id}-rt-private" })
}

resource "aws_route" "private_default" {
  route_table_id         = aws_route_table.rt_private.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.nat.id
}
########################################################
# Per-student CIDR planning
########################################################

locals {
  student_base_cidrs = {
    for id, s in var.students :
    id => cidrsubnet(var.vpc_cidr, 4, s.index)
  }

  student_public_cidrs = {
    for id, base in local.student_base_cidrs :
    id => cidrsubnet(base, 4, 1)
  }

  student_private_a_cidrs = {
    for id, base in local.student_base_cidrs :
    id => cidrsubnet(base, 4, 2)
  }

  student_private_b_cidrs = {
    for id, base in local.student_base_cidrs :
    id => cidrsubnet(base, 4, 3)
  }
}

###############################################
# Subnets
###############################################
resource "aws_subnet" "student_public" {
  for_each                = var.students
  vpc_id                  = aws_vpc.this.id
  cidr_block              = local.student_public_cidrs[each.key]
  availability_zone       = data.aws_availability_zones.az.names[0] # AZ-a
  map_public_ip_on_launch = true
  tags = merge(var.tags, {
    Name       = "cribl-${var.cohort_id}-${each.key}-public-a"
    Tier       = "public"
    student_id = each.key
  })
}

resource "aws_subnet" "student_private_a" {
  for_each                = var.students
  vpc_id                  = aws_vpc.this.id
  cidr_block              = local.student_private_a_cidrs[each.key]
  availability_zone       = data.aws_availability_zones.az.names[0] # AZ-a
  map_public_ip_on_launch = false
  tags = merge(var.tags, {
    Name       = "cribl-${var.cohort_id}-${each.key}-private-a"
    Tier       = "private"
    student_id = each.key
  })
}

resource "aws_subnet" "student_private_b" {
  for_each                = var.students
  vpc_id                  = aws_vpc.this.id
  cidr_block              = local.student_private_b_cidrs[each.key]
  availability_zone       = data.aws_availability_zones.az.names[1] # AZ-b
  map_public_ip_on_launch = false
  tags = merge(var.tags, {
    Name       = "cribl-${var.cohort_id}-${each.key}-private-b"
    Tier       = "private"
    student_id = each.key
  })
}

###############################################
# Associations
###############################################
resource "aws_route_table_association" "student_public_assoc" {
  for_each       = var.students
  subnet_id      = aws_subnet.student_public[each.key].id
  route_table_id = aws_route_table.rt_public.id
}

resource "aws_route_table_association" "priv_a_assoc" {
  for_each       = var.students
  subnet_id      = aws_subnet.student_private_a[each.key].id
  route_table_id = aws_route_table.rt_private.id
}

resource "aws_route_table_association" "priv_b_assoc" {
  for_each       = var.students
  subnet_id      = aws_subnet.student_private_b[each.key].id
  route_table_id = aws_route_table.rt_private.id
}