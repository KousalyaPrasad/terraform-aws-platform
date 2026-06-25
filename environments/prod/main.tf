###############################################################################
# environments/prod/main.tf
###############################################################################

terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    bucket         = "my-tf-state-prod"
    key            = "terraform-aws-platform/prod/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "tf-state-lock"
    encrypt        = true
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = local.common_tags
  }
}

locals {
  env  = "prod"
  name = "${var.project}-${local.env}"

  common_tags = {
    Project     = var.project
    Environment = local.env
    ManagedBy   = "Terraform"
  }
}

module "iam" {
  source      = "../../modules/iam"
  name        = local.name
  secret_arns = var.secret_arns
  tags        = local.common_tags
}

module "vpc" {
  source = "../../modules/vpc"

  name                  = local.name
  vpc_cidr              = "10.1.0.0/16"
  availability_zones    = ["${var.aws_region}a", "${var.aws_region}b", "${var.aws_region}c"]
  public_subnet_cidrs   = ["10.1.0.0/24", "10.1.1.0/24", "10.1.2.0/24"]
  private_subnet_cidrs  = ["10.1.10.0/24", "10.1.11.0/24", "10.1.12.0/24"]
  isolated_subnet_cidrs = ["10.1.20.0/24", "10.1.21.0/24", "10.1.22.0/24"]

  single_nat_gateway       = false # one NAT GW per AZ for HA
  enable_flow_logs         = true
  flow_log_role_arn        = module.iam.flow_log_role_arn
  flow_log_destination_arn = module.cloudwatch_pre.flow_log_group_arn

  tags = local.common_tags
}

# Minimal CW log group for flow logs (created before VPC)
module "cloudwatch_pre" {
  source        = "../../modules/cloudwatch"
  name          = local.name
  alb_arn_suffix = ""
  asg_name       = ""
  db_identifier  = ""
  tags           = local.common_tags
}

module "bastion" {
  source = "../../modules/ec2"

  name                  = local.name
  vpc_id                = module.vpc.vpc_id
  public_subnet_id      = module.vpc.public_subnet_ids[0]
  key_name              = var.bastion_key_name
  instance_type         = "t3.micro"
  allowed_cidr_blocks   = var.bastion_allowed_cidrs
  instance_profile_name = module.iam.app_instance_profile_name

  tags = local.common_tags
}

module "alb" {
  source = "../../modules/alb"

  name              = local.name
  vpc_id            = module.vpc.vpc_id
  public_subnet_ids = module.vpc.public_subnet_ids
  certificate_arn   = var.certificate_arn

  enable_deletion_protection = true

  tags = local.common_tags
}

module "asg" {
  source = "../../modules/asg"

  name                      = local.name
  vpc_id                    = module.vpc.vpc_id
  private_subnet_ids        = module.vpc.private_subnet_ids
  target_group_arn          = module.alb.target_group_arn
  alb_security_group_id     = module.alb.alb_security_group_id
  bastion_security_group_id = module.bastion.bastion_security_group_id
  instance_profile_arn      = module.iam.app_instance_profile_arn

  instance_type    = "t3.large"
  desired_capacity = 3
  min_size         = 2
  max_size         = 12
  cpu_target_value = 50

  tags = local.common_tags
}

module "rds" {
  source = "../../modules/rds"

  name                  = local.name
  vpc_id                = module.vpc.vpc_id
  isolated_subnet_ids   = module.vpc.isolated_subnet_ids
  app_security_group_id = module.asg.app_security_group_id

  instance_class          = "db.r6g.large"
  allocated_storage       = 100
  db_name                 = var.db_name
  db_username             = var.db_username
  db_password             = var.db_password
  multi_az                = true
  deletion_protection     = true
  skip_final_snapshot     = false
  backup_retention_period = 14
  monitoring_role_arn     = module.iam.rds_monitoring_role_arn

  tags = local.common_tags
}

module "cloudwatch" {
  source = "../../modules/cloudwatch"

  name           = local.name
  alb_arn_suffix = module.alb.alb_arn
  asg_name       = module.asg.asg_name
  db_identifier  = "${local.name}-postgres"
  alert_email    = var.alert_email
  alarm_actions  = [module.cloudwatch.sns_topic_arn]

  log_retention_days    = 90
  alb_5xx_threshold     = 5
  alb_latency_threshold = 0.5

  tags = local.common_tags

  depends_on = [module.alb, module.asg, module.rds]
}
