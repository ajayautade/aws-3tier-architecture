# -----------------------------------------------
# Dev Environment - Main Configuration
# Composes all modules together
# -----------------------------------------------

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Environment = "dev"
      Project     = var.project_name
      ManagedBy   = "terraform"
    }
  }
}

# ---- VPC ----
module "vpc" {
  source = "../../modules/vpc"

  project_name          = var.project_name
  vpc_cidr              = var.vpc_cidr
  public_subnet_cidrs   = var.public_subnet_cidrs
  private_subnet_cidrs  = var.private_subnet_cidrs
  database_subnet_cidrs = var.database_subnet_cidrs
  availability_zones    = var.availability_zones
}

# ---- Security Groups ----
module "security_groups" {
  source = "../../modules/security-groups"

  project_name = var.project_name
  vpc_id       = module.vpc.vpc_id
  my_ip        = var.my_ip
}

# ---- Application Load Balancer ----
module "alb" {
  source = "../../modules/alb"

  project_name      = var.project_name
  vpc_id            = module.vpc.vpc_id
  alb_sg_id         = module.security_groups.alb_sg_id
  public_subnet_ids = module.vpc.public_subnet_ids
}

# ---- Auto Scaling Group ----
module "asg" {
  source = "../../modules/asg"

  project_name       = var.project_name
  instance_type      = var.instance_type
  key_name           = var.key_name
  app_sg_id          = module.security_groups.app_sg_id
  private_subnet_ids = module.vpc.private_subnet_ids
  target_group_arn   = module.alb.target_group_arn
  desired_capacity   = var.desired_capacity
  min_size           = var.min_size
  max_size           = var.max_size
  db_host            = module.rds.db_endpoint
  db_name            = var.db_name
  db_user            = var.db_user
  db_password        = var.db_password
}

# ---- RDS MySQL ----
module "rds" {
  source = "../../modules/rds"

  project_name       = var.project_name
  database_subnet_ids = module.vpc.database_subnet_ids
  db_sg_id           = module.security_groups.db_sg_id
  instance_class     = var.db_instance_class
  db_name            = var.db_name
  db_user            = var.db_user
  db_password        = var.db_password
  multi_az           = false
}
