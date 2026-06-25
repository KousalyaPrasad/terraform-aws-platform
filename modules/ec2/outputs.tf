###############################################################################
# modules/ec2/outputs.tf
###############################################################################

output "bastion_public_ip"        { value = aws_eip.bastion.public_ip }
output "bastion_instance_id"      { value = aws_instance.bastion.id }
output "bastion_security_group_id" { value = aws_security_group.bastion.id }
