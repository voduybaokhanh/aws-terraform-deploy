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
