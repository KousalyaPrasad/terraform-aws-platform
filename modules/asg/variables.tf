###############################################################################
# modules/asg/variables.tf
###############################################################################

variable "name"                    { type = string }
variable "vpc_id"                  { type = string }
variable "private_subnet_ids"      { type = list(string) }
variable "target_group_arn"        { type = string }
variable "alb_security_group_id"   { type = string }
variable "bastion_security_group_id" { type = string }
variable "instance_profile_arn"    { type = string }
variable "ami_id"                  { type = string; default = "" }
variable "instance_type"           { type = string; default = "t3.medium" }
variable "root_volume_size"        { type = number; default = 20 }
variable "app_port"                { type = number; default = 8080 }
variable "desired_capacity"        { type = number; default = 2 }
variable "min_size"                { type = number; default = 1 }
variable "max_size"                { type = number; default = 6 }
variable "cpu_target_value"        { type = number; default = 60 }
variable "user_data"               { type = string; default = "#!/bin/bash\necho 'Bootstrap complete'" }
variable "tags"                    { type = map(string); default = {} }
