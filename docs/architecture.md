# Architecture

## Overview

```
                    ┌──────────────────────────────────────────────────────┐
                    │                      AWS Region                       │
                    │                                                        │
  Internet ────────►│  ┌──────────────────────────────────────────────────┐ │
                    │  │                       VPC                          │ │
                    │  │  10.0.0.0/16 (dev) / 10.1.0.0/16 (prod)          │ │
                    │  │                                                    │ │
                    │  │  Public Subnets                                    │ │
                    │  │  ┌────────────┐  ┌─────────────┐                 │ │
                    │  │  │    ALB     │  │ NAT Gateway │                 │ │
                    │  │  │  (public)  │  │  + EIP      │                 │ │
                    │  │  └─────┬──────┘  └──────┬──────┘                 │ │
                    │  │        │                 │ (outbound)              │ │
                    │  │  Private Subnets         │                         │ │
                    │  │  ┌─────▼──────────────────────┐                  │ │
                    │  │  │  Auto Scaling Group          │                  │ │
                    │  │  │  EC2 (AL2023, gp3, IMDSv2)  │                  │ │
                    │  │  │  ┌──────┐ ┌──────┐          │                  │ │
                    │  │  │  │ EC2  │ │ EC2  │  ...     │                  │ │
                    │  │  │  └──────┘ └──────┘          │                  │ │
                    │  │  └──────────────┬──────────────┘                  │ │
                    │  │                 │                                  │ │
                    │  │  Isolated Subnets                                 │ │
                    │  │  ┌─────────────▼─────────────┐                   │ │
                    │  │  │  RDS PostgreSQL Multi-AZ   │                   │ │
                    │  │  │  Primary + Standby Replica │                   │ │
                    │  │  └───────────────────────────┘                   │ │
                    │  │                                                    │ │
                    │  │  Public Subnets (separate AZ)                     │ │
                    │  │  ┌────────────┐                                   │ │
                    │  │  │  Bastion   │ ← SSH from allowed CIDRs          │ │
                    │  │  │    EC2     │                                   │ │
                    │  │  └────────────┘                                   │ │
                    │  └──────────────────────────────────────────────────┘ │
                    └──────────────────────────────────────────────────────┘
```

## Component Descriptions

### VPC
- Three tiers: Public, Private (app), Isolated (database)
- Two or three AZs depending on environment
- One NAT Gateway per AZ in prod for HA; single NAT in dev to reduce cost
- VPC Flow Logs enabled in prod (CloudWatch Logs)

### ALB
- Internet-facing, deployed across public subnets
- HTTP → HTTPS redirect; TLS 1.3 enforced
- Access logs stored in S3 (prod)
- Deletion protection enabled in prod

### Auto Scaling Group
- Launch template with Amazon Linux 2023 (latest AMI)
- IMDSv2 enforced (hop limit 1)
- Root EBS volume encrypted with gp3
- Target Tracking policy: scale on CPU (target 50–60%)
- Instance refresh uses rolling strategy (50% min healthy)

### EC2 Bastion
- Single instance in a public subnet
- Elastic IP attached
- SSH only from whitelisted CIDRs
- SSM Session Manager also enabled (via IAM role)

### RDS PostgreSQL
- Multi-AZ in staging and prod (single-AZ in dev)
- Encrypted at rest (KMS), encrypted in transit
- Performance Insights enabled (7-day retention)
- Enhanced Monitoring (60s interval)
- Automated backups: 7 days (dev), 14 days (prod)
- Logs exported to CloudWatch: `postgresql`, `upgrade`

### IAM Roles
| Role | Principal | Permissions |
|------|-----------|-------------|
| `app-role` | EC2 | SSM, CloudWatch Agent, Secrets Manager (read) |
| `rds-monitoring` | monitoring.rds | Enhanced monitoring |
| `flow-log-role` | vpc-flow-logs | CloudWatch Logs write |

### CloudWatch
- Log groups: `/app/<name>`, `/aws/rds/…/postgresql`
- Dashboard: ALB request count, 5XX errors, p99 latency; ASG CPU; RDS CPU & storage
- Alarms: ALB 5XX, ALB p99 latency, RDS CPU > 80%, RDS free storage < 5 GB, ASG CPU > 85%
- SNS topic with email subscription for alert delivery

## Security Posture

- No EC2 instances or RDS are directly internet-accessible
- All EBS volumes and RDS storage are encrypted
- IMDSv2 enforced on all EC2 instances
- Least-privilege IAM roles; secrets stored in AWS Secrets Manager
- Security groups follow allow-list model (deny by default)

## Cost Considerations (dev vs prod)

| Resource | Dev | Prod |
|----------|-----|------|
| NAT Gateway | 1 (single AZ) | 3 (one per AZ) |
| EC2 instance type | t3.small | t3.large |
| ASG desired | 1 | 3 |
| RDS instance | db.t3.micro | db.r6g.large |
| RDS Multi-AZ | No | Yes |
| Backup retention | 1 day | 14 days |
