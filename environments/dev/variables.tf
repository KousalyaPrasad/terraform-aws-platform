###############################################################################
# environments/dev/variables.tf
###############################################################################

variable "project"              { type = string; default = "myapp" }
variable "aws_region"           { type = string; default = "us-east-1" }
variable "bastion_key_name"     { type = string }
variable "bastion_allowed_cidrs" { type = list(string) }
variable "db_name"              { type = string; default = "appdb" }
variable "db_username"          { type = string; default = "appuser" }
variable "db_password"          { type = string; sensitive = true }
variable "alert_email"          { type = string; default = "" }
