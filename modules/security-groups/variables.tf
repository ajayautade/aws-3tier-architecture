variable "project_name" {
  description = "Name prefix for resources"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID"
  type        = string
}

variable "my_ip" {
  description = "Your IP for SSH access (CIDR format)"
  type        = string
  default     = "0.0.0.0/0"
}
