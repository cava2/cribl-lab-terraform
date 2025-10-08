output "haproxy_public_ips" {
  description = "Map: student => HAProxy public IP"
  value       = { for k, i in aws_instance.haproxy : k => i.public_ip }
}

output "haproxy_instance_ids" {
  description = "Map: student => HAProxy instance ID"
  value       = { for k, i in aws_instance.haproxy : k => i.id }
}

