###############################################################################
# environments/dev/main.tf
###############################################################################

terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Uncomment and configure for remote state
  # backend "s3" {
  #   bucket         = "my-tf-state-dev"
  #   key            = "terraform-aws-platform/dev/terraform.tfstate"
  #   region         = "us-east-1"
  #   dynamodb_table = "tf-state-lock"
  #   encrypt        = true
  # }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = local.common_tags
  }
}

locals {
  env  = "dev"
  name = "${var.project}-${local.env}"

  common_tags = {
    Project     = var.project
    Environment = local.env
    ManagedBy   = "Terraform"
  }
}

# ── IAM ───────────────────────────────────────────────────────────────────────
module "iam" {
  source = "../../modules/iam"
  name   = local.name
  tags   = local.common_tags
}

# ── VPC ───────────────────────────────────────────────────────────────────────
module "vpc" {
  source = "../../modules/vpc"

  name                  = local.name
  vpc_cidr              = "10.0.0.0/16"
  availability_zones    = ["${var.aws_region}a", "${var.aws_region}b"]
  public_subnet_cidrs   = ["10.0.0.0/24", "10.0.1.0/24"]
  private_subnet_cidrs  = ["10.0.10.0/24", "10.0.11.0/24"]
  isolated_subnet_cidrs = ["10.0.20.0/24", "10.0.21.0/24"]

  single_nat_gateway = true # save cost in dev

  enable_flow_logs         = false
  flow_log_role_arn        = module.iam.flow_log_role_arn
  flow_log_destination_arn = ""

  tags = local.common_tags
}

# ── Bastion ───────────────────────────────────────────────────────────────────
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

# ── ALB ───────────────────────────────────────────────────────────────────────
module "alb" {
  source = "../../modules/alb"

  name              = local.name
  vpc_id            = module.vpc.vpc_id
  public_subnet_ids = module.vpc.public_subnet_ids
  target_port       = 8080
  health_check_path = "/health"

  enable_deletion_protection = false

  tags = local.common_tags
}

# ── Auto Scaling Group ────────────────────────────────────────────────────────
module "asg" {
  source = "../../modules/asg"

  name                      = local.name
  vpc_id                    = module.vpc.vpc_id
  private_subnet_ids        = module.vpc.private_subnet_ids
  target_group_arn          = module.alb.target_group_arn
  alb_security_group_id     = module.alb.alb_security_group_id
  bastion_security_group_id = module.bastion.bastion_security_group_id
  instance_profile_arn      = module.iam.app_instance_profile_arn

  instance_type    = "t3.small"
  desired_capacity = 1
  min_size         = 1
  max_size         = 3

  tags = local.common_tags
}

# ── RDS ───────────────────────────────────────────────────────────────────────
module "rds" {
  source = "../../modules/rds"

  name                  = local.name
  vpc_id                = module.vpc.vpc_id
  isolated_subnet_ids   = module.vpc.isolated_subnet_ids
  app_security_group_id = module.asg.app_security_group_id

  instance_class           = "db.t3.micro"
  db_name                  = var.db_name
  db_username              = var.db_username
  db_password              = var.db_password
  multi_az                 = false
  deletion_protection      = false
  skip_final_snapshot      = true
  backup_retention_period  = 1
  monitoring_role_arn      = module.iam.rds_monitoring_role_arn

  tags = local.common_tags
}

# ── CloudWatch ────────────────────────────────────────────────────────────────
module "cloudwatch" {
  source = "../../modules/cloudwatch"

  name           = local.name
  alb_arn_suffix = module.alb.alb_arn
  asg_name       = module.asg.asg_name
  db_identifier  = "${local.name}-postgres"
  alert_email    = var.alert_email

  tags = local.common_tags

  depends_on = [module.alb, module.asg, module.rds]
}
