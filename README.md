# AWS 3-Tier Architecture with Terraform

Production-ready AWS 3-tier architecture provisioned entirely with Terraform. Deploys a Flask application across multiple availability zones with auto scaling and a managed MySQL database.

![Terraform](https://img.shields.io/badge/Terraform-7B42BC?style=for-the-badge&logo=terraform&logoColor=white)
![AWS](https://img.shields.io/badge/AWS-FF9900?style=for-the-badge&logo=amazonaws&logoColor=white)
![Python](https://img.shields.io/badge/Python-3776AB?style=for-the-badge&logo=python&logoColor=white)
![MySQL](https://img.shields.io/badge/MySQL_8.0-4479A1?style=for-the-badge&logo=mysql&logoColor=white)

---

## Architecture

```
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

| Tier | Layer | Components | Subnets |
|------|-------|-----------|---------|
| **1. Presentation** | Public | ALB, NAT Gateway | `10.0.1.0/24`, `10.0.2.0/24` |
| **2. Application** | Private | EC2 (ASG), Flask App | `10.0.3.0/24`, `10.0.4.0/24` |
| **3. Data** | Isolated | RDS MySQL 8.0 | `10.0.5.0/24`, `10.0.6.0/24` |

---

## Features

- **High Availability** — Resources spread across 2 AZs
- **Auto Scaling** — EC2 fleet scales between 2-6 instances based on CPU usage
- **Managed Database** — RDS MySQL 8.0 with automated backups
- **Security** — Chained security groups (ALB → App → DB), no direct DB access
- **Remote State** — Terraform state stored in S3 with DynamoDB locking
- **Modular Design** — Reusable Terraform modules for each component

---

## Project Structure

```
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
├── .gitignore
├── Makefile
└── README.md
```

---

## Prerequisites

- [Terraform](https://www.terraform.io/downloads) >= 1.5
- [AWS CLI](https://aws.amazon.com/cli/) configured with valid credentials
- An EC2 key pair created in us-east-1

---

## How to Deploy

### Step 1: Initialize Backend

First, create the S3 bucket and DynamoDB table for remote state:

```bash
chmod +x scripts/init-backend.sh
./scripts/init-backend.sh
```

### Step 2: Configure Variables

Edit `environments/dev/terraform.tfvars` and set:

```hcl
my_ip    = "YOUR_IP/32"        # Your public IP for SSH
key_name = "your-key-pair"     # Your EC2 key pair name
```

### Step 3: Deploy

```bash
# Initialize terraform
make init

# Preview changes
make plan

# Deploy infrastructure
make apply
```

### Step 4: Access the App

After deployment, Terraform will output the ALB DNS name:

```
alb_dns_name = "three-tier-app-alb-123456.us-east-1.elb.amazonaws.com"
```

Open it in your browser to see the Flask app.

---

## Security Group Rules

```
Internet ──[80/443]──> ALB SG ──[80]──> App SG ──[3306]──> DB SG
                                          ▲
                                  [22]────┘
                              (Your IP only)
```

Each tier only allows traffic from the tier directly above it. The database is fully isolated from the internet.

---

## Auto Scaling

The ASG monitors CPU utilization via CloudWatch:

| Metric | Threshold | Action | Cooldown |
|--------|-----------|--------|----------|
| CPU > 70% | 2 evaluation periods | Add 1 instance | 120s |
| CPU < 30% | 5 evaluation periods | Remove 1 instance | 300s |

Scaling bounds: **min 2** → **max 6** instances.

---

## Clean Up

To destroy all resources and avoid charges:

```bash
make destroy
```

---

## Cost Estimate (Dev)

| Resource | Monthly Cost |
|----------|-------------|
| 2x t3.micro EC2 | ~$15 |
| NAT Gateway | ~$32 |
| ALB | ~$16 |
| RDS db.t3.micro | ~$13 |
| **Total** | **~$77/month** |

---

## Flask App

The deployed Flask application shows:

- A greeting message: **"Hello, How are You doing Today?"**
- Author credit: **Ajay Autade**
- The EC2 instance ID serving the request (proves load balancing)
- Database connection status (proves RDS connectivity)

Health check endpoint at `/health` returns `{"status": "healthy"}` for the ALB target group.

---

## Author

**Ajay Autade**

---

## License

MIT
