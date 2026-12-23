terraform {
  required_version = ">= 1.11" # write-only attributes: no password is stored in the state

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.7"
    }
  }

  backend "s3" {} # one state per environment, configured by infra/run.sh
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Application = var.app
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}

locals {
  name = "${var.app}-${var.environment}"
}
