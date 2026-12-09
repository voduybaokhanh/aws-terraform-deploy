terraform {
  # Matches the hashicorp/terraform:1.9.8 image used by scripts/terraform-emulator.sh and CI.
  required_version = "~> 1.9.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.80"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}
