
variable "students" {
  description = "Map of students (keys = initials)"
  type        = map(any)
}

variable "student_privates" {
  description = "Map: student => [private_a_subnet_id, private_b_subnet_id]"
  type        = map(list(string))
}

variable "worker_sg_ids" {
  description = "Map: student => worker SG ID"
  type        = map(string)
}

variable "ami_id" {
  description = "AMI to use for worker"
  type        = string
}

variable "instance_type" {
  description = "Worker instance type"
  type        = string
  default     = "t3.small"
}

variable "iam_instance_profile_name" {
  description = "Optional SSM profile name (set to empty to skip)"
  type        = string
  default     = ""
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
