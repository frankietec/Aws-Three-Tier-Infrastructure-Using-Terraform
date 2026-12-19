
# RDS (PostgreSQL) in private subnets
#
# - Database deployed in private subnets.
# - Access restricted to the EKS node security group.
# - Storage encryption enabled.
# - Automated backups retained for 7 days.
# - Final snapshot required before deletion.
# - Deletion protection enabled.

# RDS subnet group
resource "aws_db_subnet_group" "rds_subnets" {
  name       = "${var.project_name}-${var.environment}-rds-subnet-group"
  subnet_ids = module.vpc.private_subnets

  tags = {
    Project = var.project_name
    Env     = var.environment
  }
}

# RDS security group
resource "aws_security_group" "rds_sg" {
  name        = "${var.project_name}-${var.environment}-rds-sg"
  description = "Allow PostgreSQL access from EKS nodes"
  vpc_id      = module.vpc.vpc_id

  ingress {
    description     = "PostgreSQL from EKS nodes"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [module.eks.node_security_group_id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Project = var.project_name
    Env     = var.environment
  }
}

# RDS PostgreSQL instance
resource "aws_db_instance" "postgres" {
  identifier        = "${var.project_name}-${var.environment}-rds"
  engine            = "postgres"
  engine_version    = "16.11"
  instance_class    = var.rds_instance_type
  allocated_storage = var.rds_allocated_storage

  db_name  = var.rds_dbname
  username = var.rds_username
  password = var.rds_password
  port     = var.rds_port

  # Network security
  db_subnet_group_name   = aws_db_subnet_group.rds_subnets.name
  vpc_security_group_ids = [aws_security_group.rds_sg.id]
  publicly_accessible    = false

  # Storage security
  storage_encrypted = true

  # Backup protection
  backup_retention_period = 7
  copy_tags_to_snapshot   = true

  # Deletion protection
  deletion_protection       = true
  skip_final_snapshot       = false
  final_snapshot_identifier = "${var.project_name}-${var.environment}-rds-final"

  tags = {
    Project = var.project_name
    Env     = var.environment
  }
}
