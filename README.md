# aws-terraform-deploy

Deploy one containerised Go service (`catalog` from
[minipc-shop](https://github.com/voduybaokhanh/minipc-shop), pinned commit) to AWS with Terraform and
GitHub Actions: VPC, ECS Fargate, RDS PostgreSQL, ALB, Secrets Manager, ECR, CloudWatch.

> Status: skeleton. Sections below are filled in as each part lands.

## Architecture

```mermaid
flowchart LR
  Dev[Developer starts the deploy workflow] --> Build[Build catalog image]
  Build --> Registry[Image registry]
  Dev --> Plan[Terraform apply]
  Plan --> Net[Private network with public and database subnets]
  Plan --> Db[Catalog database]
  Plan --> Secret[Stored database credentials]
  Plan --> Svc[Catalog service on containers]
  Registry --> Svc
  Secret --> Svc
  Svc --> Db
  Visitor[Visitor] --> Lb[Public load balancer]
  Lb --> Svc
  Svc --> Logs[Logs and 5xx alarm]
```

## Pinned tool versions

| Tool | Version |
| --- | --- |
| Terraform | pinned in `infra/terraform/versions.tf` |
| AWS provider | `hashicorp/aws ~> 5.x`, lock file committed |
| Go (image build) | pinned in `Dockerfile` |
