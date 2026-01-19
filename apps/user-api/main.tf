terraform {
  required_version = ">= 1.0.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-2"
}

variable "environment" {
  default = "dev"
}

resource "aws_sns_topic" "user_notifications" {
  name = "user-api-notifications-${var.environment}"
  
  tags = {
    Name        = "user-api-notifications"
    Environment = var.environment
  }
}
