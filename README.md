# AWS 3-Tier Architecture with Terraform

> **Write-up:** [how this project is built, decision by decision](https://ajayautade.com/projects/aws-3tier-architecture) · **Related:** [A 3-tier AWS architecture in Terraform, tier by tier](https://ajayautade.com/blog/aws-3-tier-architecture-terraform)


Production-ready AWS 3-tier architecture provisioned entirely with Terraform. Deploys a Flask application across multiple availability zones with auto scaling and a managed MySQL database.

![Terraform](https://img.shields.io/badge/Terraform-7B42BC?style=for-the-badge&logo=terraform&logoColor=white)
![AWS](https://img.shields.io/badge/AWS-FF9900?style=for-the-badge&logo=amazonaws&logoColor=white)
![Python](https://img.shields.io/badge/Python-3776AB?style=for-the-badge&logo=python&logoColor=white)
![MySQL](https://img.shields.io/badge/MySQL_8.0-4479A1?style=for-the-badge&logo=mysql&logoColor=white)

---

## 🏗 Architecture

```text
                        ┌─────────────────────────────────────────────────┐
                        │              AWS Cloud (us-east-1)              │
                        │                                                 │
   Users ──── Internet ─┤── Internet Gateway                              │
                        │        │                                        │
                        │  ┌─────▼──────────────────────────────────────┐ │
                        │  │          VPC (10.0.0.0/16)                 │ │
                        │  │                                            │ │
                        │  │  ┌── Public Subnets ────────────────────┐  │ │
                        │  │  │                                      │  │ │
                        │  │  │  ┌─────────────┐   ┌─────────────┐  │  │ │
                        │  │  │  │ ALB (AZ-1a) │   │ ALB (AZ-1b) │  │  │ │
                        │  │  │  └──────┬──────┘   └──────┬──────┘  │  │ │
                        │  │  │         │    NAT Gateway   │        │  │ │
                        │  │  └─────────┼──────────────────┼────────┘  │ │
                        │  │            │                  │            │ │
                        │  │  ┌── Private Subnets (App) ───────────┐   │ │
                        │  │  │         │                  │        │   │ │
                        │  │  │  ┌──────▼──────┐   ┌──────▼──────┐ │   │ │
                        │  │  │  │  EC2 (Flask) │   │  EC2 (Flask) │ │   │ │
                        │  │  │  │  Auto Scale  │   │  Auto Scale  │ │   │ │
                        │  │  │  └──────┬──────┘   └──────┬──────┘ │   │ │
                        │  │  └─────────┼──────────────────┼───────┘   │ │
                        │  │            │                  │            │ │
                        │  │  ┌── Private Subnets (DB) ────────────┐   │ │
                        │  │  │         │                  │        │   │ │
                        │  │  │  ┌──────▼──────┐   ┌──────▼──────┐ │   │ │
                        │  │  │  │ RDS Primary │   │ RDS Standby │ │   │ │
                        │  │  │  │ (MySQL 8.0) │   │ (Multi-AZ)  │ │   │ │
                        │  │  │  └─────────────┘   └─────────────┘ │   │ │
                        │  │  └────────────────────────────────────┘   │ │
                        │  └───────────────────────────────────────────┘ │
                        └─────────────────────────────────────────────────┘
```

### Three Tiers
| Tier | Layer | Components | Subnets | Purpose |
|------|-------|-----------|---------|---------|
| **1. Presentation** | Public | ALB, NAT Gateway | `10.0.1.0/24`, `10.0.2.0/24` | Ingress traffic distribution and egress internet access. |
| **2. Application** | Private | EC2 (ASG), Flask App | `10.0.3.0/24`, `10.0.4.0/24` | Core business logic layer running on scalable compute. |
| **3. Data** | Isolated | RDS MySQL 8.0 | `10.0.5.0/24`, `10.0.6.0/24` | Persistent, highly available relational data storage. |

---

## ✨ Features

- **High Availability** — Resources inherently spread across 2 Availability Zones (AZs) for fault tolerance.
- **Dynamic Auto Scaling** — EC2 fleet dynamically scales between 2-6 instances based on CloudWatch CPU utilization metrics.
- **Managed Database** — Amazon RDS MySQL 8.0 configured with automated backups and Multi-AZ capability.
- **Zero-Trust Security** — Chained security groups limit traffic exclusively: ALB → App → DB. Direct database access from the internet is impossible.
- **Robust State Management** — Dedicated S3 bucket for remote state with DynamoDB table enforcing state locks to prevent race conditions during CI/CD.
- **Modular IaC Design** — Highly reusable Terraform modules (`vpc`, `alb`, `asg`, `rds`, `security-groups`) promoting DRY principles.

---

## 📂 Project Structure

```bash
aws-3tier-architecture/
├── modules/
│   ├── vpc/                    # VPC, Subnets, IGW, NAT, Routes
│   ├── security-groups/        # ALB, App, DB security groups
│   ├── alb/                    # Load Balancer + Target Group
│   ├── asg/                    # Launch Template + Auto Scaling
│   └── rds/                    # RDS MySQL instance
├── environments/
│   └── dev/                    # Dev environment configuration
├── app/                        # Flask application source
│   ├── app.py
│   ├── requirements.txt
│   └── templates/
│       └── index.html
├── scripts/
│   └── init-backend.sh         # Creates S3 + DynamoDB for state
├── Makefile
└── README.md
```

---

## 🚀 Getting Started

### Prerequisites

- [Terraform](https://www.terraform.io/downloads) >= 1.5
- [AWS CLI](https://aws.amazon.com/cli/) configured `(~/.aws/credentials)`
- An EC2 key pair created in `us-east-1` (or your target region)

### Step 1: Initialize Remote State Backend
Terraform needs a secure place to store its state file. This script sets up an S3 bucket and a DynamoDB table for locking.
```bash
chmod +x scripts/init-backend.sh
./scripts/init-backend.sh
```

### Step 2: Configure Environment Variables
Inside `environments/dev/terraform.tfvars`, map your specific configurations:
```hcl
my_ip    = "YOUR_IP/32"        # Your public IP for optional SSH access
key_name = "your-key-pair"     # Your existing EC2 key pair name
```

### Step 3: Deploy via Make Workflow
Use the provided `Makefile` to safely run the Terraform pipeline:
```bash
# Initialize terraform providers and remote backend
make init

# Preview the infrastructural changes
make plan

# Execute the deployment (~5-10 mins due to RDS provisioning)
make apply
```

### Step 4: Access the Application
Once the apply is complete, Terraform will output the ALB DNS name:
```
alb_dns_name = "three-tier-app-alb-123456.us-east-1.elb.amazonaws.com"
```
Paste this URL into your browser to view the live Flask application dynamically retrieving data from the RDS backend!

---

## 🛡️ Security Group Rules Visualization

```text
Internet ──[80/443]──> ALB SG ──[80]──> App SG ──[3306]──> DB SG
                                          ▲
                                  [22]────┘
                              (Bastion/Admin IP)
```

1. **ALB SG**: Only accepts HTTP/HTTPS from `0.0.0.0/0`.
2. **App SG**: Only accepts HTTP from the `ALB SG`, and SSH from a specific Admin IP.
3. **DB SG**: Only accepts MySQL connections (Port 3306) from the `App SG`.

---

## 📈 Auto Scaling Behavior

The ASG constantly evaluates CloudWatch metrics. Target tracking ensures the app remains highly responsive.

| Metric | Threshold | Action | Cooldown |
|--------|-----------|--------|----------|
| CPU > 70% | 2 evaluation periods | Add 1 instance | 120s |
| CPU < 30% | 5 evaluation periods | Remove 1 instance | 300s |

*Fleet Configuration: min: 2 instances | desired: 2 instances | max: 6 instances*

---

## 🧹 Clean Up
To prevent ongoing AWS charges when you're done testing:
```bash
make destroy
```

---

## 💡 Key Learnings & DevOps Concepts Applied
- **Idempotency**: Leveraging Terraform so that running `apply` multiple times only alters what has uniquely changed.
- **State Locking**: Utilizing DynamoDB to ensure multiple team members running deployments simultaneously don't corrupt the AWS state graph.
- **Immutable Infrastructure**: Instead of SSH'ing into servers to install software, configuring `userdata.sh` scripts in the ASG Launch Template to bootstrap instances automatically on launch.

---
**Maintained by**: [Ajay Autade](https://github.com/ajayautade) | **License**: MIT
