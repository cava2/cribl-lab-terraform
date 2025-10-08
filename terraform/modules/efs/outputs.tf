output "efs_dns" {
  description = "Map: student => EFS DNS name"
  value       = { for k, fs in aws_efs_file_system.this : k => fs.dns_name }
}

output "efs_ids" {
  description = "Map: student => EFS filesystem ID"
  value       = { for k, fs in aws_efs_file_system.this : k => fs.id }
}

output "mount_target_ids" {
  description = "Map: '<student>-<idx>' => mount target ID"
  value       = { for k, mt in aws_efs_mount_target.mt : k => mt.id }
}

