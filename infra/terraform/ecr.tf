resource "aws_ecr_repository" "catalog" {
  name                 = "${var.name_prefix}/catalog"
  image_tag_mutability = "MUTABLE"
  force_delete         = true # lets `terraform destroy` remove a repo that still holds images

  image_scanning_configuration {
    scan_on_push = true
  }
}
