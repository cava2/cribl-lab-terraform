variable "region" {
  type        = string
  default     = "eu-west-2"
  description = "AWS region"
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "cohort_id" {
  type        = string
  default     = ""
  description = "Cohort identifier; if blank, defaults to terraform.workspace"
}

variable "students" {
  type = map(any)
}

variable "user_cidrs" {
  type    = list(string)
  default = ["0.0.0.0/0"]
}

variable "ssh_cidrs" {
  type    = list(string)
  default = ["0.0.0.0/0"]
}
