variable "tags" {
  type    = map(string)
  default = {}
}

variable "vpc_id" {
  type = string
}

variable "students" {
  type = map(any)
}

variable "user_cidrs" {
  type = list(string)
}

variable "ssh_cidrs" {
  type    = list(string)
  default = ["0.0.0.0/0"]
}
variable "region"    { type = string }

variable "cohort_id" { type = string }
