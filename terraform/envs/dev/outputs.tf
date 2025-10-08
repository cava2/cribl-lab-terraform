output "vpc_id" {
  description = "VPC ID for the cohort"
  value       = module.network.vpc_id
}

output "student_public_subnets" {
  description = "Map of student => public subnet IDs"
  value       = module.network.student_public_subnets
}

output "student_private_subnets" {
  description = "Map of student => private subnet IDs"
  value       = module.network.student_private_subnets
}

output "efs_dns_per_student" {
  description = "Map of student => EFS DNS name"
  value       = module.efs.efs_dns
}

output "leaders_ips" {
  description = "Map of student => leader private IPs"
  value       = module.leaders.leader_private_ips
}

output "worker_private_ips" {
  description = "Map of student => worker private IP"
  value       = module.workers.worker_private_ips
}

output "haproxy_public_ips" {
  description = "Map of student => HAProxy auto-assigned public IPs (if not using EIP)"
  value       = module.haproxy_lite.haproxy_public_ips
}

output "haproxy_eip_ips" {
  description = "Map of student => Elastic IP for HAProxy"
  value       = { for k, e in aws_eip.haproxy : k => e.public_ip }
}


# Collect all key info per student in one map
locals {
  student_ids = keys(var.students)
}

output "student_summary" {
  description = "Per-student summary: leader IPs, worker IP, HAProxy IP/EIP, EFS DNS, and subnets."
  value = {
    for sid in local.student_ids :
    sid => {
      leader_ips  = module.leaders.leader_private_ips[sid]    # [leader_a, leader_b]
      worker_ip   = module.workers.worker_private_ips[sid]    # single IP
      haproxy_eip = try(aws_eip.haproxy[sid].public_ip, null) # EIP if you enabled it
      efs_dns     = module.efs.efs_dns[sid]
    }
  }
}
