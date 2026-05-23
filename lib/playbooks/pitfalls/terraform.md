# Pitfalls — Terraform / OpenTofu

> Author: Gautam V · Version: 1.0.0
> Read by `devops`, `security`, `reviewer` when IaC family is terraform.

## Versions / pinning

- **Floating `~> X.Y`** on critical providers — pin precisely.
- **Module sources without ref** (`?ref=v1.2.3`) — pin tags or commit SHAs.
- **Terraform CLI version not pinned** in `terraform.required_version`.
- **`required_providers` missing** in modules.

## State

- **Local state in `terraform.tfstate`** — use a remote backend (S3 + DynamoDB, GCS, Azure Blob, Terraform Cloud).
- **No state locking** (DynamoDB / leasing).
- **State not encrypted at rest.**
- **One state for many envs** — separate per env or per stack.
- **`terraform import` without committing the resulting code.**

## Modules

- **Modules that consume root-level variables directly** — pass them in.
- **Modules with `count`/`for_each` mixed at the top level** — refactor to per-resource.
- **`null_resource` with provisioners** — usually a smell; prefer real resources.
- **`local-exec` in production paths** — non-deterministic.

## Secrets / sensitive

- **Secrets in `*.tfvars` committed.**
- **Outputs marked `sensitive = false` that contain secrets.**
- **`terraform plan` output piped to logs** without redaction.

## IAM

- **`Action: "*"` / `Resource: "*"`** outside of bootstrap.
- **`AssumeRolePolicy` allowing any principal in the account.**
- **Long-lived access keys** used in CI — use OIDC.
- **Roles with no `MaxSessionDuration` set** when humans assume.

## Networking

- **`0.0.0.0/0` ingress** on a security group not facing the public internet intentionally.
- **VPC endpoints missing** for S3 / DynamoDB / Secrets Manager → traffic exits the VPC.
- **Public subnets misnamed as private**; verify route tables.

## RDS / databases

- **`publicly_accessible = true`** without explicit ADR.
- **`storage_encrypted = false`.**
- **No `deletion_protection`.**
- **No `final_snapshot` config** when `skip_final_snapshot = false`.
- **`backup_retention_period = 0`.**
- **DB password as plaintext variable** — use Secrets Manager.

## Lambda / Functions

- **Lambda role too broad** — scope to specific resources.
- **No timeout / memory tuning.**
- **No reserved concurrency** for hot Lambdas.
- **No VPC config** when DB access is needed; or excessive VPC ENIs from too many Lambdas.
- **No tracing (`tracing_config = "Active"`).**

## API Gateway

- **`authorization = "NONE"` on a non-public route** without ADR.
- **`api_key_required = false` everywhere** — at least throttle.
- **Stage variables holding secrets.**
- **No throttling / quota.**

## CI workflow

- **`terraform apply` on PR** — apply only on merge to main.
- **`terraform plan` output not posted to PR** for review.
- **No `tflint` / `tfsec` / `checkov` in CI.**
- **No `terraform fmt -check`.**

## Drift

- **Resources changed in console** without code update — schedule a drift detector.
- **`terraform refresh`** abused to mask drift instead of reconciling.

## Tagging

- **No required-tag policy** — at minimum: `project`, `env`, `owner`, `cost-center`.
- **Tags only on top-level resources** — many cloud providers tag children separately.

## Code quality

- **Magic strings everywhere** — use locals and named values.
- **Output sprawl** — only output what consumers need.
- **`depends_on` everywhere** — usually means a missing reference.
- **`count = var.enabled ? 1 : 0`** without considering `for_each` clarity.
