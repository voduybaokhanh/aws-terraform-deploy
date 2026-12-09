variable "aws_region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "us-east-1"
}

variable "emulator_endpoint" {
  description = "Base URL of the AWS Emulator (e.g. https://127.0.0.1:9297). Leave null for real AWS."
  type        = string
  default     = null
}

variable "name_prefix" {
  description = "Prefix for resource names."
  type        = string
  default     = "catalog-demo"
}

variable "availability_zones" {
  description = "Two AZs to use. Null looks up the first two available in the region."
  type        = list(string)
  default     = null
}

variable "vpc_cidr" {
  description = "CIDR block of the VPC."
  type        = string
  default     = "10.20.0.0/16"
}

variable "image_tag" {
  description = "Tag of the catalog image in ECR."
  type        = string
  default     = "latest"
}

variable "container_port" {
  description = "Port the catalog container listens on."
  type        = number
  default     = 8080
}

variable "redis_addr" {
  description = "REDIS_ADDR passed to the service. Redis is optional for the catalog (cache-aside), so a placeholder is used and no ElastiCache is created."
  type        = string
  default     = "localhost:6379"
}

variable "desired_count" {
  description = "Number of Fargate tasks."
  type        = number
  default     = 1
}

variable "db_name" {
  description = "Database name."
  type        = string
  default     = "catalog"
}

variable "db_username" {
  description = "Database master user name."
  type        = string
  default     = "catalog"
}

variable "log_retention_days" {
  description = "CloudWatch log retention."
  type        = number
  default     = 7
}
