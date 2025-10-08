variable "vpc_cidr" {
  type = string
}
variable "tags" {
  type    = map(string)
  default = {}
}

# key = student initials, .index = stable integer used to carve CIDRs
variable "students" {
  type = map(object({ index : number }))
}

variable "cohort_id" {
  type        = string
  description = "Cohort identifier used in Name tags"
}

variable "region"    { type = string }