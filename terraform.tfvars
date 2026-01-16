aws_region      = "us-east-2"
project_name    = "my-awesome-project"
environment     = "dev"
cidr_block      = "192.168.0.0/16"
public_subnets  = ["192.168.1.0/24", "192.168.2.0/24"]
private_subnets = ["192.168.3.0/24", "192.168.4.0/24"]
rds = {
  allocated_storage           = 20
  db_name                     = "mydb"
  engine                      = "postgres"
  engine_version              = "15"
  instance_class              = "db.t3.micro"
  username                    = "dbadmin"
  skip_final_snapshot         = true
  parameter_group_name        = "default.postgres15"
  db_subnet_group_name        = "mydb-subnet-group"
  manage_master_user_password = true
  backup_retention_period     = 0
  create_custom_subnet_group  = true
}

app = {
  instance_type    = "t3.micro"
  min_size         = 1
  max_size         = 3
  desired_capacity = 1
  port             = 80
  protocol         = "HTTP"
  health_check = {
    path                = "/"
    matcher             = "200"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }
  user_data = <<-EOF
    #!/bin/bash
    dnf update -y
    dnf install -y nginx
    systemctl start nginx
    systemctl enable nginx
  EOF
}
