output "leader_private_ips" {
  description = "Map: student => [leader_a_ip, leader_b_ip]"
  value = {
    for k in keys(var.students) :
    k => [
      aws_instance.leader_a[k].private_ip,
      aws_instance.leader_b[k].private_ip
    ]
  }
}

output "leader_instance_ids" {
  description = "Map: student => [leader_a_id, leader_b_id]"
  value = {
    for k in keys(var.students) :
    k => [
      aws_instance.leader_a[k].id,
      aws_instance.leader_b[k].id
    ]
  }
}

