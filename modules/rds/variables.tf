###############################################################################
# modules/rds/variables.tf
###############################################################################

variable "name"                   { type = string }
variable "vpc_id"                 { type = string }
variable "isolated_subnet_ids"    { type = list(string) }
variable "app_security_group_id"  { type = string }
variable "engine_version"         { type = string; default = "15.5" }
variable "instance_class"         { type = string; default = "db.t3.medium" }
variable "allocated_storage"      { type = number; default = 20 }
variable "db_name"                { type = string }
variable "db_username"            { type = string }
variable "db_password"            { type = string; sensitive = true }
variable "multi_az"               { type = bool; default = true }
variable "deletion_protection"    { type = bool; default = false }
variable "skip_final_snapshot"    { type = bool; default = true }
variable "backup_retention_period" { type = number; default = 7 }
variable "kms_key_arn"            { type = string; default = "" }
variable "monitoring_role_arn"    { type = string; default = "" }
variable "tags"                   { type = map(string); default = {} }
