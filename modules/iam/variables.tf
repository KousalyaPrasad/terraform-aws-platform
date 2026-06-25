###############################################################################
# modules/iam/variables.tf
###############################################################################

variable "name"        { type = string }
variable "secret_arns" { type = list(string); default = [] }
variable "tags"        { type = map(string); default = {} }

###############################################################################
# modules/iam/outputs.tf
###############################################################################

output "app_role_arn"             { value = aws_iam_role.app.arn }
output "app_instance_profile_arn" { value = aws_iam_instance_profile.app.arn }
output "app_instance_profile_name" { value = aws_iam_instance_profile.app.name }
output "rds_monitoring_role_arn"  { value = aws_iam_role.rds_monitoring.arn }
output "flow_log_role_arn"        { value = aws_iam_role.flow_log.arn }
