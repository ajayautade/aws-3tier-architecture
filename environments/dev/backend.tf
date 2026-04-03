# -----------------------------------------------
# Dev Environment - Backend Configuration
# S3 remote state + DynamoDB locking
# -----------------------------------------------

terraform {
  backend "s3" {
    bucket         = "ajay-terraform-state-2025"
    key            = "aws-3tier/dev/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "terraform-state-lock"
    encrypt        = true
  }
}
