
# This will create one AWS key pair named cribl-haproxy-key and save the private key to:
# terraform/envs/dev/cribl-{var.cohort.id}-haproxy-key.pem

# Generate a fresh RSA private key
resource "tls_private_key" "haproxy_key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

# Upload the public key to AWS as an EC2 Key Pair
resource "aws_key_pair" "haproxy_key" {
  key_name   = "cribl-${local.cohort_id}-haproxy-key" # appears in EC2 console -> Key-pairs
  public_key = tls_private_key.haproxy_key.public_key_openssh
}

# Write the private key to a local file
resource "local_file" "haproxy_private_key" {
  content         = tls_private_key.haproxy_key.private_key_pem
  filename        = "./keys/cribl-${local.cohort_id}-haproxy-key.pem"
  file_permission = "0600"
}

# Handy outputs
output "haproxy_key_name" {
  value = aws_key_pair.haproxy_key.key_name
}

# stays hidden in CLI unless you explicitly request it
output "haproxy_private_key" {
  value     = tls_private_key.haproxy_key.private_key_pem
  sensitive = true
}
