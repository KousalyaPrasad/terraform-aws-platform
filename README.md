# terraform-aws-platform

Production-grade AWS infrastructure built with Terraform. Covers VPC, public/private subnets, NAT Gateway, ALB, Auto Scaling Group, EC2, RDS (Multi-AZ), IAM Roles, and CloudWatch monitoring.

## Architecture

```
Internet
   │
   ▼
[ALB] (public subnets)
   │
   ▼
[Auto Scaling Group / EC2] (private subnets)
   │
   ▼
[RDS Multi-AZ] (isolated subnets)
```

Outbound traffic from private subnets routes through a NAT Gateway in the public subnet.

## Repository Structure

```
terraform-aws-platform/
├── modules/
│   ├── vpc/            # VPC, subnets, NAT GW, route tables
│   ├── alb/            # Application Load Balancer + target group
│   ├── asg/            # Auto Scaling Group + launch template
│   ├── ec2/            # Standalone EC2 (bastion)
│   ├── rds/            # RDS PostgreSQL Multi-AZ
│   ├── iam/            # IAM roles & instance profiles
│   └── cloudwatch/     # Alarms, log groups, dashboards
├── environments/
│   ├── dev/
│   ├── staging/
│   └── prod/
├── docs/
│   └── architecture.md
└── README.md
```

## Prerequisites

| Tool | Minimum version |
|------|----------------|
| Terraform | >= 1.6.0 |
| AWS CLI | >= 2.x |
| AWS Provider | ~> 5.0 |

## Quick Start

```bash
# 1. Clone
git clone https://github.com/<your-org>/terraform-aws-platform.git
cd terraform-aws-platform

# 2. Configure AWS credentials
export AWS_PROFILE=my-profile   # or use environment variables

# 3. Deploy dev environment
cd environments/dev
cp terraform.tfvars.example terraform.tfvars   # fill in values
terraform init
terraform plan
terraform apply
```

## Environments

| Environment | Description |
|-------------|-------------|
| `dev` | Single-AZ, smaller instance types, no deletion protection |
| `staging` | Multi-AZ, mirrors prod sizing |
| `prod` | Multi-AZ, deletion protection, enhanced monitoring |

## Module Inputs / Outputs

See `docs/architecture.md` and each module's own `README.md` (variables.tf + outputs.tf).

## Security Notes

- EC2 instances run in **private subnets** — no direct internet access.
- Bastion host in public subnet is the only SSH entry point.
- RDS is in isolated subnets with no route to the internet.
- All secrets should be stored in **AWS Secrets Manager**; reference them via `data "aws_secretsmanager_secret_version"`.
- IAM roles follow **least-privilege** principle.

## License

MIT
