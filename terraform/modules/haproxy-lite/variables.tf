variable "students" {
  description = "Map of students (keys = initials)"
  type        = map(any)
}

variable "student_publics" {
  description = "Map: student => public subnet ID"
  type        = map(string)
}

variable "haproxy_sg_ids" {
  description = "Map: student => haproxy SG ID"
  type        = map(string)
}

variable "ami_id" {
  description = "AMI to use (e.g., Amazon Linux 2023 x86_64)"
  type        = string
}

variable "instance_type" {
  description = "HAProxy instance type"
  type        = string
  default     = "t3.small"
}

variable "iam_instance_profile_name" {
  description = "Optional SSM profile name (set to empty to skip)"
  type        = string
  default     = ""
}

variable "key_name" {
  description = "EC2 key pair name for SSH"
  type        = string
}

variable "tags" {
  description = "Common tags"
  type        = map(string)
  default     = {}
}

variable "region"    { type = string }

variable "cohort_id" { type = string }
