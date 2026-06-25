###############################################################################
# modules/cloudwatch/variables.tf
###############################################################################

variable "name"                  { type = string }
variable "alb_arn_suffix"        { type = string }
variable "asg_name"              { type = string }
variable "db_identifier"         { type = string }
variable "alarm_actions"         { type = list(string); default = [] }
variable "alert_email"           { type = string; default = "" }
variable "log_retention_days"    { type = number; default = 30 }
variable "alb_5xx_threshold"     { type = number; default = 10 }
variable "alb_latency_threshold" { type = number; default = 1 }
variable "tags"                  { type = map(string); default = {} }
