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

resource "aws_sns_topic" "payment_notifications" {
  name = "payment-api-notifications-${var.environment}"
  
  tags = {
    Name        = "payment-api-notifications"
    Environment = var.environment
  }
}
