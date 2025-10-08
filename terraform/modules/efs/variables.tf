variable "students" {
  description = "Map of student IDs (keys = initials)"
  type        = map(any)
}

variable "student_privates" {
  description = "Map of student => [private_subnet_a, private_subnet_b]"
  type        = map(list(string))
}

variable "efs_sg_ids" {
  description = "Map of student => EFS Security Group ID"
  type        = map(string)
}

variable "tags" {
  description = "Common tags to apply to resources"
  type        = map(string)
  default     = {}
}

variable "cohort_id" {
  type        = string
  description = "Cohort identifier used in Name tags"
}
variable "region"    { type = string }
