output "vpc_id" { value = aws_vpc.this.id }

output "student_public_subnets" {
  description = "Map: student_id => public subnet id"
  value       = { for k, s in aws_subnet.student_public : k => s.id }
}

output "student_private_subnets" {
  description = "Map: student_id => [private_a, private_b]"
  value = {
    for k in keys(aws_subnet.student_private_a) :
    k => [aws_subnet.student_private_a[k].id, aws_subnet.student_private_b[k].id]
  }
}