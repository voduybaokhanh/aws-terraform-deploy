# aws-terraform-deploy

Deploys one containerised Go service, `catalog` from
[minipc-shop](https://github.com/voduybaokhanh/minipc-shop) (pinned commit `fb4a39a`), to AWS with Terraform and
GitHub Actions: VPC, ECS Fargate, RDS PostgreSQL, ALB, Secrets Manager, ECR, CloudWatch.

**Status, stated plainly:** the Terraform code validates and was applied, read back and destroyed against the
[AWS Emulator](https://github.com/aws/aws-emulator) on a laptop. The GitHub workflows have never run on GitHub.
Nothing from this repo has been deployed to real AWS.

## Architecture

```mermaid
flowchart LR
  Visitor[Visitor] --> Lb[Public load balancer]
  subgraph PublicNet[Public subnets in 2 zones]
    Lb --> Svc[Catalog service, 1 small container]
  end
  subgraph PrivateNet[Private subnets, no internet route]
    Db[(Catalog database)]
  end
  Svc -->|only the service may connect| Db
  Secret[Stored database credentials] -->|injected at container start| Svc
  Registry[Image registry] -->|image pulled| Svc
  Svc --> Logs[Logs, kept 7 days]
  Lb -.-> Alarm[Alarm when a container fails its health check]
```

No NAT gateway: containers run in public subnets with a public IP to reach the registry and logs. It saves the
hourly NAT charge; the service security group still only accepts traffic from the load balancer.
Redis is optional for the catalog (cache-aside), so `REDIS_ADDR` is the placeholder `localhost:6379` and no cache is created.

## Deploy flow

```mermaid
flowchart TD
  A[Maintainer starts the deploy workflow] --> B[Sign in to AWS through OIDC, no stored keys]
  B --> C[Create image registry]
  C --> D[Build and push catalog image]
  D --> E[Create or update all infrastructure]
  E --> F[Wait until the service is stable]
  F --> G{Health check on the load balancer OK?}
  G -- Yes --> H[Print service URL]
  G -- No --> I[Workflow fails]
  H --> J[Maintainer runs the workflow with action destroy after the demo]
```

## Repository layout

| Path                            | What                                                                                                               |
| ------------------------------- | ------------------------------------------------------------------------------------------------------------------ |
| `Dockerfile`                    | Builds `cmd/catalog` of minipc-shop at build arg `MINIPC_SHOP_REF` (default: pinned SHA). Non-root, `HEALTHCHECK`. |
| `infra/terraform/`              | All AWS resources (`network.tf`, `database.tf`, `iam.tf`, `ecr.tf`, `alb.tf`, `ecs.tf`, `monitoring.tf`).          |
| `emulator/Dockerfile`           | AWS Emulator image (no public image exists; built from the vendor RPM).                                            |
| `scripts/emulator.sh`           | `build`, `up`, `down` for the emulator container.                                                                  |
| `scripts/terraform-emulator.sh` | Runs Terraform from a Docker image against the emulator.                                                           |
| `.github/workflows/`            | `terraform-emulator.yml` (push and PR on `infra/**`), `deploy.yml` (manual).                                       |

## Pinned tool versions

| Tool             | Version                                                             |
| ---------------- | ------------------------------------------------------------------- |
| Terraform        | `~> 1.9.0`, run as `hashicorp/terraform:1.9.8`                      |
| AWS provider     | `hashicorp/aws ~> 5.80`, locked to 5.100.0 in `.terraform.lock.hcl` |
| Random provider  | `hashicorp/random ~> 3.6`, locked in `.terraform.lock.hcl`          |
| Go (image build) | `golang:1.25.5-alpine3.21`, runtime `alpine:3.21.3`                 |
| actionlint       | `rhysd/actionlint:1.7.7`                                            |

## Run it locally (no AWS account, nothing installed except Docker)

Catalog image against a local Postgres:

```bash
docker build -t catalog:local .
docker network create catalog-net
docker run -d --name catalog-pg --network catalog-net -e POSTGRES_PASSWORD=localtest -e POSTGRES_DB=catalog postgres:17.2-alpine
docker run -d --name catalog --network catalog-net -p 127.0.0.1:18080:8080 \
  -e DATABASE_URL='postgres://postgres:localtest@catalog-pg:5432/catalog?sslmode=disable' \
  -e REDIS_ADDR=localhost:6379 catalog:local
curl -i http://127.0.0.1:18080/healthz && curl -s http://127.0.0.1:18080/products | head -c 200
```

Terraform against the AWS Emulator (state is throwaway: the emulator deletes everything when it stops):

```bash
scripts/emulator.sh build && scripts/emulator.sh up     # https://127.0.0.1:9297, loopback only
scripts/terraform-emulator.sh init
scripts/terraform-emulator.sh apply
scripts/terraform-emulator.sh state list
scripts/terraform-emulator.sh destroy
scripts/emulator.sh down
```

`emulator_endpoint` is the provider switch: when set, every service endpoint points at the emulator and credential,
account-id and metadata checks are skipped. When unset, the normal AWS provider is used. Do not run the wrapper
against a real account; it always sets the emulator endpoint.

## Deploy to real AWS (manual, costs money)

One-time setup, outside this repo:

1. Create an S3 bucket for Terraform state (the runner is discarded after each run, so `destroy` needs remote state).
2. Create the GitHub OIDC identity provider in IAM (`token.actions.githubusercontent.com`).
3. Create an IAM role trusted by that provider for this repository only (`sub` = `repo:<owner>/<repo>:*`),
   with permissions for EC2/VPC, ECS, ECR, ELB, RDS, IAM roles, Secrets Manager, CloudWatch and the state bucket.
4. In the repository settings add **variables** (not secrets): `AWS_ROLE_ARN`, `TF_STATE_BUCKET`, optionally `AWS_REGION`.

Then run the **deploy** workflow (`action: deploy`). When the demo is over, run it again with `action: destroy`.
Prices: <https://aws.amazon.com/pricing/>. Destroy after the demo.

## Measured results

All numbers come from one laptop (4 cores, 11 GB RAM, Docker 29.1.3). Each is a single measurement unless noted.

| Item                                         | Result                                                                                                 |
| -------------------------------------------- | ------------------------------------------------------------------------------------------------------ |
| Catalog image size                           | 44.3 MB                                                                                                |
| Catalog image build, no cache                | 119 s                                                                                                  |
| Local proof                                  | `GET /healthz` returned 200, `GET /products` returned 200 with 20 products, container health `healthy` |
| AWS Emulator image size / build              | 2.43 GB / 178 s                                                                                        |
| `terraform init` (providers downloaded)      | 28 s                                                                                                   |
| `terraform fmt -check`, `terraform validate` | clean, clean                                                                                           |
| `terraform apply` from empty state, emulator | 105 s, measured twice with the same result                                                             |
| `terraform destroy`, emulator                | 79 s                                                                                                   |
| Resources created                            | 37 managed (plus 3 data sources), 0 failed                                                             |
| actionlint 1.7.7                             | both workflows pass                                                                                    |

The two slowest resources: RDS instance 1 m 21 s, ALB 1 m 0 s.

Managed resources by area:

| Area                | Count | Resources                                                                                    |
| ------------------- | ----- | -------------------------------------------------------------------------------------------- |
| Network             | 20    | VPC, internet gateway, 4 subnets, 2 route tables, 4 associations, 3 security groups, 5 rules |
| Database and secret | 5     | random password, subnet group, RDS instance, secret, secret version                          |
| IAM                 | 3     | task execution role and policy, task role                                                    |
| Registry            | 1     | ECR repository                                                                               |
| Load balancer       | 3     | ALB, target group, listener                                                                  |
| Container service   | 4     | log group, cluster, task definition, service                                                 |
| Monitoring          | 1     | unhealthy-hosts alarm                                                                        |

## Limits

- The emulator is a local test double. A successful apply there means the provider calls were accepted, not that
  the service runs. It is not for production or security testing, and nothing here claims to run on AWS.
- Read-back after apply is not clean. `terraform plan` shows 3 in-place changes, all on security group rules, because
  the emulator returns the referenced group id with an account prefix:
  `referenced_security_group_id = "000000000000/sg-00000000000000097" -> "sg-00000000000000097"`.
  Real AWS returns no prefix, so this is expected to be emulator-only; not verified on AWS.
- The data plane is not tested on the emulator: pushing an image to the emulated ECR failed with
  `dial tcp 127.0.0.1:39255: connect: connection refused` because only port 9297 is published.
  The container, database connection and ALB route are proven only by the local Docker run above.
- The GitHub workflows were linted but never run. The deploy workflow's OIDC, remote state and ECR steps are untested.
- No state locking table; the deploy workflow serialises runs with a concurrency group instead.
- Containers get public IPs (no NAT). The database has no public access and accepts only the service security group.
- The database password lives in Secrets Manager and in Terraform state (state is not committed).
- Redis is a placeholder, so the cache is always a miss and the service logs a warning per request.
