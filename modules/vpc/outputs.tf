###############################################################################
# modules/vpc/outputs.tf
###############################################################################

output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.this.id
}

output "vpc_cidr" {
  value = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs of the private (app) subnets"
  value       = aws_subnet.private[*].id
}

output "isolated_subnet_ids" {
  description = "IDs of the isolated (database) subnets"
  value       = aws_subnet.isolated[*].id
}

output "nat_gateway_ids" {
  value = aws_nat_gateway.this[*].id
}

output "internet_gateway_id" {
  value = aws_internet_gateway.this.id
}
