variable "aws_region" {
  description = "The AWS region where resources will be managed"
  type        = string
  default     = "us-east-2"
}

variable "project_name" {
  description = "The name of your startup"
  type        = string
}

variable "environment" {
  description = "Deployment environment (e.g., dev, prod)"
  type        = string
}

variable "cidr_block" {
  description = "The CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnets" {
  description = "List of public subnets"
  type        = list(string)
}

variable "private_subnets" {
  description = "List of private subnets"
  type        = list(string)
}

variable "rds" {
  description = "The RDS instance configuration"
  type = object({
    allocated_storage             = number
    db_name                       = string
    engine                        = string
    engine_version                = string
    instance_class                = string
    manage_master_user_password   = bool
    username                      = string
    db_subnet_group_name          = string
    parameter_group_name          = string
    create_custom_parameter_group = optional(bool, false)
    create_custom_subnet_group    = optional(bool, false)
    storage_type                  = optional(string, "gp2")
    max_allocated_storage         = optional(number, 0)
    backup_retention_period       = optional(number, 7)
    backup_window                 = optional(string, "03:00-04:00")
    maintenance_window            = optional(string, "Mon:04:00-Mon:05:00")
    multi_az                      = optional(bool, false)
    deletion_protection           = optional(bool, false)
    skip_final_snapshot           = optional(bool, true)
    storage_encrypted             = optional(bool, true)
    performance_insights_enabled  = optional(bool, false)
  })
}

variable "app" {
  description = "Application server configuration"
  type = object({
    instance_type    = optional(string, "t3.micro")
    min_size         = optional(number, 1)
    max_size         = optional(number, 3)
    desired_capacity = optional(number, 1)
    port             = optional(number, 80)
    protocol         = optional(string, "HTTP")
    health_check = optional(object({
      path                = optional(string, "/")
      matcher             = optional(string, "200")
      interval            = optional(number, 30)
      timeout             = optional(number, 5)
      healthy_threshold   = optional(number, 2)
      unhealthy_threshold = optional(number, 2)
    }), {})
    user_data = optional(string, <<-EOF
      #!/bin/bash
      dnf update -y
      dnf install -y nginx
      systemctl start nginx
      systemctl enable nginx
    EOF
    )
  })
  default = {}
}
