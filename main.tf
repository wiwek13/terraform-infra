data "aws_availability_zones" "available" {
  state = "available"
}

resource "aws_vpc" "main" {
  cidr_block = var.cidr_block
}


resource "aws_subnet" "public" {
  for_each          = toset(var.public_subnets)
  vpc_id            = aws_vpc.main.id
  cidr_block        = each.value
  availability_zone = element(data.aws_availability_zones.available.names, index(var.public_subnets, each.value) % 2)

  tags = {
    Name = "public-${each.key}"
  }
}
resource "aws_subnet" "private" {
  for_each          = toset(var.private_subnets)
  vpc_id            = aws_vpc.main.id
  cidr_block        = each.value
  availability_zone = element(data.aws_availability_zones.available.names, index(var.private_subnets, each.value) % 2)

  tags = {
    Name = "private-${each.key}"
  }
}

resource "aws_internet_gateway" "gw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "main"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.gw.id
  }

  tags = {
    Name = "public"
  }
}

resource "aws_route_table_association" "public" {
  for_each       = aws_subnet.public
  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

# NAT Gateway for private subnet internet access
resource "aws_eip" "nat" {
  domain = "vpc"

  tags = {
    Name = "${var.project_name}-nat-eip"
  }

  depends_on = [aws_internet_gateway.gw]
}

resource "aws_nat_gateway" "main" {
  allocation_id = aws_eip.nat.id
  subnet_id     = values(aws_subnet.public)[0].id

  tags = {
    Name = "${var.project_name}-nat"
  }

  depends_on = [aws_internet_gateway.gw]
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.main.id
  }

  tags = {
    Name = "private"
  }
}

resource "aws_route_table_association" "private" {
  for_each       = aws_subnet.private
  subnet_id      = each.value.id
  route_table_id = aws_route_table.private.id
}


#Database: Deploy a PostgreSQL RDS instance configured with a db.t3.micro
data "aws_db_parameter_group" "default" {
  count = var.rds.create_custom_parameter_group ? 0 : 1
  name  = var.rds.parameter_group_name
}

resource "aws_db_parameter_group" "custom" {
  count  = var.rds.create_custom_parameter_group ? 1 : 0
  name   = var.rds.parameter_group_name
  family = "${var.rds.engine}${var.rds.engine_version}"

  tags = {
    Name = var.rds.parameter_group_name
  }
}

resource "aws_db_instance" "default" {
  allocated_storage            = var.rds.allocated_storage
  db_name                      = var.rds.db_name
  engine                       = var.rds.engine
  engine_version               = var.rds.engine_version
  instance_class               = var.rds.instance_class
  manage_master_user_password  = var.rds.manage_master_user_password
  username                     = var.rds.username
  db_subnet_group_name         = var.rds.create_custom_subnet_group ? aws_db_subnet_group.default[0].name : var.rds.db_subnet_group_name
  parameter_group_name         = var.rds.create_custom_parameter_group ? aws_db_parameter_group.custom[0].name : data.aws_db_parameter_group.default[0].name
  vpc_security_group_ids       = [aws_security_group.rds.id]
  publicly_accessible          = false
  storage_type                 = var.rds.storage_type
  max_allocated_storage        = var.rds.max_allocated_storage
  backup_retention_period      = var.rds.backup_retention_period
  backup_window                = var.rds.backup_window
  maintenance_window           = var.rds.maintenance_window
  multi_az                     = var.rds.multi_az
  deletion_protection          = var.rds.deletion_protection
  skip_final_snapshot          = var.rds.skip_final_snapshot
  storage_encrypted            = var.rds.storage_encrypted
  performance_insights_enabled = var.rds.performance_insights_enabled
}


resource "aws_db_subnet_group" "default" {
  count      = var.rds.create_custom_subnet_group ? 1 : 0
  name       = var.rds.db_subnet_group_name
  subnet_ids = [for subnet in aws_subnet.private : subnet.id]

  tags = {
    Name = var.rds.db_name
  }
}