variable "name" { type = string }
variable "vpc_id" { type = string }
variable "subnet_ids" { type = list(string) }
variable "allowed_sg_id" { type = string }
variable "db_instance_class" { type = string }

locals {
  databases = {
    auth      = "auth_db"
    flag      = "flags_db"
    targeting = "targeting_db"
  }
  username = "postgres"
}

resource "random_password" "db" {
  for_each = local.databases
  length   = 24
  special  = false
}

resource "aws_db_subnet_group" "this" {
  name       = "${var.name}-db-subnets"
  subnet_ids = var.subnet_ids
}

resource "aws_security_group" "rds" {
  name        = "${var.name}-rds-sg"
  description = "PostgreSQL a partir do cluster EKS"
  vpc_id      = var.vpc_id

  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [var.allowed_sg_id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_db_instance" "this" {
  for_each = local.databases

  identifier             = "${var.name}-${each.key}-db"
  engine                 = "postgres"
  engine_version         = "16"
  instance_class         = var.db_instance_class
  allocated_storage      = 20
  db_name                = each.value
  username               = local.username
  password               = random_password.db[each.key].result
  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.rds.id]
  publicly_accessible    = false
  storage_encrypted      = true

  skip_final_snapshot     = true
  backup_retention_period = 0
  apply_immediately       = true
}

output "endpoints" {
  value = { for k, v in aws_db_instance.this : k => v.address }
}

output "db_names" { value = local.databases }
output "username" { value = local.username }

output "passwords" {
  value     = { for k, v in random_password.db : k => v.result }
  sensitive = true
}
