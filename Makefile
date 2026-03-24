.PHONY: init plan apply destroy clean

# Variables
ENV ?= dev
DIR = environments/$(ENV)

# Initialize terraform
init:
	cd $(DIR) && terraform init

# Plan changes
plan:
	cd $(DIR) && terraform plan -var-file=terraform.tfvars

# Apply infrastructure
apply:
	cd $(DIR) && terraform apply -var-file=terraform.tfvars -auto-approve

# Destroy infrastructure
destroy:
	cd $(DIR) && terraform destroy -var-file=terraform.tfvars -auto-approve

# Format all terraform files
fmt:
	terraform fmt -recursive

# Validate configuration
validate:
	cd $(DIR) && terraform validate

# Show current state
show:
	cd $(DIR) && terraform show

# Initialize backend resources (S3 + DynamoDB)
init-backend:
	bash scripts/init-backend.sh

# Clean up local files
clean:
	find . -name ".terraform" -type d -exec rm -rf {} +
	find . -name "*.tfstate*" -type f -delete

# Run Flask app locally
run-app:
	cd app && python3 app.py

# Full deploy workflow
deploy: init plan apply
