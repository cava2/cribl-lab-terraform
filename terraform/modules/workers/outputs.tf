output "worker_private_ips" {
  description = "Map: student => worker private IP"
  value       = { for k, i in aws_instance.worker : k => i.private_ip }
}

output "worker_instance_ids" {
  description = "Map: student => worker instance ID"
  value       = { for k, i in aws_instance.worker : k => i.id }
}

