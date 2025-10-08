variable "students" {
  description = "Map of students (keys = initials)"
  type        = map(any)
}

variable "student_privates" {
  description = "Map: student => [private_a_subnet_id, private_b_subnet_id]"
  type        = map(list(string))
}

variable "leaders_sg_ids" {
  description = "Map: student => leaders SG ID"
  type        = map(string)
}

variable "iam_instance_profile_name" {
  description = "IAM instance profile name (for SSM)"
  type        = string
}

variable "ami_id" {
  description = "AMI to use for leaders (e.g., Amazon Linux 2023 x86_64)"
  type        = string
}

variable "instance_type" {
  description = "Leader instance type"
  type        = string
  default     = "t3.medium"
}

variable "efs_dns" {
  description = "Map: student => EFS DNS name"
  type        = map(string)
}

variable "tags" {
  description = "Common tags"
  type        = map(string)
  default     = {}
}

variable "region"    { type = string }
variable "cohort_id" { type = string }
variable "key_name" {
  type = string
  default = null
}
