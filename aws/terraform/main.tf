# ------------------------------------------------------------
# Multi-Cloud Zero Trust Landing Zone — AWS entry point
# ------------------------------------------------------------

terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Uncomment and configure for a real deployment — local state is fine
  # for a personal portfolio project, but document the tradeoff.
  # backend "s3" {
  #   bucket         = "your-tfstate-bucket"
  #   key            = "landing-zone/terraform.tfstate"
  #   region         = "eu-west-2"
  #   dynamodb_table = "terraform-locks"
  #   encrypt        = true
  # }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Environment = var.environment
      Owner       = var.owner
      Project     = "multicloud-zero-trust-landing-zone"
      ManagedBy   = "terraform"
    }
  }
}
