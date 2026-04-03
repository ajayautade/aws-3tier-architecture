# -----------------------------------------------
# Dev Environment - Variable Values
# -----------------------------------------------

project_name = "three-tier-app"
aws_region   = "us-east-1"

# Network
vpc_cidr              = "10.0.0.0/16"
public_subnet_cidrs   = ["10.0.1.0/24", "10.0.2.0/24"]
private_subnet_cidrs  = ["10.0.3.0/24", "10.0.4.0/24"]
database_subnet_cidrs = ["10.0.5.0/24", "10.0.6.0/24"]
availability_zones    = ["us-east-1a", "us-east-1b"]

# Access
my_ip    = "0.0.0.0/0"     # Replace with your IP/32
key_name = "my-key-pair"   # Replace with your key pair

# Compute
instance_type    = "t3.micro"
desired_capacity = 2
min_size         = 2
max_size         = 6

# Database
db_instance_class = "db.t3.micro"
db_name           = "flaskapp"
db_user           = "admin"
