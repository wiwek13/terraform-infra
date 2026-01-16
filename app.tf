data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

module "alb" {
  source  = "terraform-aws-modules/alb/aws"
  version = "~> 9.0"

  name               = "${var.project_name}-alb"
  load_balancer_type = "application"
  vpc_id             = aws_vpc.main.id
  subnets            = [for subnet in aws_subnet.public : subnet.id]
  security_groups    = [aws_security_group.alb.id]

  listeners = {
    http = {
      port     = var.app.port
      protocol = var.app.protocol
      forward = {
        target_group_key = "app"
      }
    }
  }

  target_groups = {
    app = {
      name_prefix       = "app-"
      protocol          = var.app.protocol
      port              = var.app.port
      target_type       = "instance"
      create_attachment = false

      health_check = {
        enabled             = true
        path                = var.app.health_check.path
        port                = "traffic-port"
        healthy_threshold   = var.app.health_check.healthy_threshold
        unhealthy_threshold = var.app.health_check.unhealthy_threshold
        timeout             = var.app.health_check.timeout
        interval            = var.app.health_check.interval
        matcher             = var.app.health_check.matcher
      }
    }
  }

  tags = {
    Name = "${var.project_name}-alb"
  }
}

resource "aws_launch_template" "app" {
  name_prefix   = "${var.project_name}-"
  image_id      = data.aws_ami.amazon_linux_2023.id
  instance_type = var.app.instance_type

  network_interfaces {
    associate_public_ip_address = false
    security_groups             = [aws_security_group.ec2.id]
  }

  user_data = base64encode(var.app.user_data)

  tags = {
    Name = "${var.project_name}-launch-template"
  }
}

resource "aws_autoscaling_group" "app" {
  name_prefix         = "${var.project_name}-"
  min_size            = var.app.min_size
  max_size            = var.app.max_size
  desired_capacity    = var.app.desired_capacity
  vpc_zone_identifier = [for subnet in aws_subnet.private : subnet.id]
  target_group_arns   = [module.alb.target_groups["app"].arn]

  launch_template {
    id      = aws_launch_template.app.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "${var.project_name}-app"
    propagate_at_launch = true
  }
}
