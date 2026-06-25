###############################################################################
# modules/ec2/variables.tf
###############################################################################

variable "name"                 { type = string }
variable "vpc_id"               { type = string }
variable "public_subnet_id"     { type = string }
variable "key_name"             { type = string }
variable "instance_type"        { type = string; default = "t3.micro" }
variable "instance_profile_name" { type = string; default = "" }
variable "allowed_cidr_blocks"  { type = list(string) }
variable "tags"                 { type = map(string); default = {} }

###############################################################################
# modules/ec2/outputs.tf
###############################################################################

output "bastion_public_ip"       { value = aws_eip.bastion.public_ip }
output "bastion_instance_id"     { value = aws_instance.bastion.id }
output "bastion_security_group_id" { value = aws_security_group.bastion.id }
