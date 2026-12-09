locals {
  emulator_enabled = var.emulator_endpoint != null

  # Every service the stack touches; all of them are redirected to the emulator when it is enabled.
  emulator_services = ["cloudwatch", "cloudwatchlogs", "ec2", "ecr", "ecs", "elbv2", "iam", "rds", "secretsmanager", "sts"]
}

provider "aws" {
  region = var.aws_region

  # The emulator accepts any credentials and has no STS/metadata; the skips below are only
  # active when var.emulator_endpoint is set. Never set it for a real AWS run.
  skip_credentials_validation = local.emulator_enabled
  skip_requesting_account_id  = local.emulator_enabled
  skip_metadata_api_check     = local.emulator_enabled
  s3_use_path_style           = local.emulator_enabled

  dynamic "endpoints" {
    for_each = local.emulator_enabled ? [1] : []
    content {
      cloudwatch     = var.emulator_endpoint
      cloudwatchlogs = var.emulator_endpoint
      ec2            = var.emulator_endpoint
      ecr            = var.emulator_endpoint
      ecs            = var.emulator_endpoint
      elbv2          = var.emulator_endpoint
      iam            = var.emulator_endpoint
      rds            = var.emulator_endpoint
      secretsmanager = var.emulator_endpoint
      sts            = var.emulator_endpoint
    }
  }

  default_tags {
    tags = local.tags
  }
}
