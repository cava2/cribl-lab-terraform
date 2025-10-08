output "haproxy_sg_ids" { value = { for k, v in aws_security_group.haproxy : k => v.id } }
output "leaders_sg_ids" { value = { for k, v in aws_security_group.leaders : k => v.id } }
output "worker_sg_ids" { value = { for k, v in aws_security_group.worker : k => v.id } }
output "efs_sg_ids" { value = { for k, v in aws_security_group.efs : k => v.id } }
