# Terraform layout

There are four root modules:

| Directory | Purpose |
| --- | --- |
| `aws_infra/` | VPC, EKS cluster, managed node group, OIDC provider, ECR repositories |
| `addons/` | Cluster addons that need an existing cluster (metrics-server) |
| `staging/` | Helm release for the staging namespace |
| `production/` | Helm release for the production namespace |

Apply them in that order. Destroy them in reverse order so that Helm releases are
removed before the cluster.

## Why addons are separate

The Kubernetes and Helm providers must know the cluster endpoint before they can
be configured. Configuring those providers in the same root module that creates
the cluster makes the first apply depend on values that are unknown until apply.
Keeping cluster creation and cluster addons in separate root modules avoids that
cycle.

## Remote state

State is local by default so the example runs without extra setup. For shared or
automated deployments, configure an S3 backend (with DynamoDB locking or S3
native locking) in each environment root module, for example:

```hcl
terraform {
  backend "s3" {
    bucket         = "my-terraform-state"
    key            = "simplewebapp/staging/terraform.tfstate"
    region         = "eu-west-1"
    encrypt        = true
    dynamodb_table = "terraform-locks"
  }
}
```

Use a different `key` for each root module and do not commit state files.

## Provider versions

Provider version constraints and `.terraform.lock.hcl` files are committed so
local runs and CI resolve the same provider versions. Run
`terraform providers lock` after changing a provider constraint.
