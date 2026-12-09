resource "random_password" "db" {
  length  = 32
  special = false # keeps the value safe to embed in a connection URL
}

resource "aws_db_subnet_group" "main" {
  name       = "${var.name_prefix}-db"
  subnet_ids = aws_subnet.private[*].id

  tags = { Name = "${var.name_prefix}-db" }
}

resource "aws_db_instance" "catalog" {
  identifier        = "${var.name_prefix}-db"
  engine            = "postgres"
  engine_version    = "16"
  instance_class    = "db.t4g.micro"
  allocated_storage = 20
  storage_encrypted = true

  db_name  = var.db_name
  username = var.db_username
  password = random_password.db.result

  multi_az               = false
  publicly_accessible    = false
  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.database.id]

  # Demo stack: must be destroyable in one command.
  backup_retention_period = 0
  skip_final_snapshot     = true
  deletion_protection     = false
  apply_immediately       = true
}

# The password lives only in Secrets Manager (and in Terraform state, which is not committed).
resource "aws_secretsmanager_secret" "database" {
  name                    = "${var.name_prefix}/database"
  recovery_window_in_days = 0 # delete immediately on destroy so the name can be reused
}

resource "aws_secretsmanager_secret_version" "database" {
  secret_id = aws_secretsmanager_secret.database.id
  secret_string = jsonencode({
    password     = random_password.db.result
    database_url = "postgres://${var.db_username}:${random_password.db.result}@${aws_db_instance.catalog.address}:${aws_db_instance.catalog.port}/${var.db_name}?sslmode=require"
  })
}
