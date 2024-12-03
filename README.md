# Simple WebApp K8s IaC

[![CI](https://github.com/lexlog/simple_webapp_k8s_tf/actions/workflows/ci.yaml/badge.svg)](https://github.com/lexlog/simple_webapp_k8s_tf/actions/workflows/ci.yaml)

A small, end-to-end example of running a Flask application on AWS EKS with
Terraform and Helm. It is intended as a learning/reference project, not as a
turnkey production platform.

## What it includes

- A Flask app with liveness, readiness, and health endpoints, plus pytest tests.
- A production-style Dockerfile running Gunicorn as a non-root user.
- A reusable Helm chart with probes, resource requests/limits, an HPA, and
  optional Secret creation.
- Terraform for a VPC, EKS cluster, managed node group, ECR repositories, and
  cluster addons.
- Separate staging and production application stacks.
- GitHub Actions for linting, tests, Helm validation, and optional manual
  deployment.

## Repository layout

```text
app/                       Flask application and tests
helm/simplewebapp/         Helm chart
terraform/aws_infra/       VPC, EKS cluster, node group, ECR
terraform/addons/          Cluster addons (metrics-server)
terraform/modules/         Reusable application deployment module
terraform/staging/         Staging Helm release
terraform/production/      Production Helm release
.github/workflows/         CI and manual deployment workflows
```

## Prerequisites

- An AWS account with permissions to create VPC, EKS, IAM, ECR, and ELB resources
- AWS CLI configured (`aws configure` or SSO)
- Terraform >= 1.3 (CI uses 1.10)
- kubectl
- Helm >= 3
- Docker (only needed to build images locally)

Run `make check-prereqs` to verify the command-line tools.

> **Cost warning:** EKS, NAT gateways, and load balancers are not free. A default
> apply creates two NAT gateways and a LoadBalancer. Run `make destroy-*` when
> you are done.

## Quick start

### 1. Create the AWS infrastructure

```bash
cp terraform/aws_infra/terraform.tfvars.example terraform/aws_infra/terraform.tfvars
# Edit the file if you want a different region or cluster name.
make init
cd terraform/aws_infra
terraform apply
```

### 2. Point kubectl at the cluster

```bash
aws eks update-kubeconfig --name simple-eks-cluster --region eu-west-1
kubectl get nodes
```

### 3. Install cluster addons

The metrics server is required for the HorizontalPodAutoscaler.

```bash
cd ../addons
terraform init
terraform apply
```

### 4. Build and push an image

Create the image in the staging ECR repository. The repository URL is printed by
`terraform -chdir=terraform/aws_infra output ecr_repository_url_dev`.

```bash
make build IMAGE_TAG=1.0.0
make push IMAGE_TAG=1.0.0 AWS_ACCOUNT_ID=<your-account-id>
```

Alternatively, trigger the **CI/CD Pipeline** workflow from GitHub Actions. It
builds the image, pushes it to ECR, and deploys to the environment you select.

### 5. Deploy the application

```bash
cd terraform/staging
terraform init
terraform apply \
  -var="image_tag=1.0.0" \
  -var="image_repository=<account-id>.dkr.ecr.eu-west-1.amazonaws.com/simplewebapp-test-repo-dev"
```

Use `terraform/production` with `simplewebapp-test-repo-prod` for production.
`make deploy ENV=staging IMAGE_TAG=1.0.0 IMAGE_REPOSITORY=<ecr-url>` wraps the
same command.

Get the service URL:

```bash
kubectl get svc simplewebapp-flask-service -n staging
```

## Configuration

### Terraform

Each root module has a `terraform.tfvars.example`. Copy it to `terraform.tfvars`
and adjust the values. Terraform state is local by default: configure a remote
backend (for example S3 + DynamoDB locking) before using this with a team. See
[terraform/README.md](terraform/README.md) for the root-module layout and apply
order.

Key variables:

| Variable | Default | Description |
| --- | --- | --- |
| `cluster_name` | `simple-eks-cluster` | EKS cluster name |
| `kubernetes_version` | `1.36` | EKS Kubernetes version |
| `aws_region` | `eu-west-1` | AWS region |
| `cluster_public_access_cidrs` | `["0.0.0.0/0"]` | CIDRs allowed to reach the public EKS API |

Restrict `cluster_public_access_cidrs` for anything other than a sandbox.

### Helm values

The chart reads standard values from `helm/simplewebapp/values.yaml`; the
staging and production stacks override them with
`terraform/{staging,production}/values-*.yaml`.

The chart creates a Secret by default using the base64 placeholders in the
values files. Those placeholders decode to `replace-me` and must be changed.
For real workloads, set `secrets.create=false` and `secrets.existingSecret` to a
Secret managed outside Helm (External Secrets, SOPS, Sealed Secrets, etc.) so
that secrets never live in Git.

```yaml
secrets:
  create: false
  existingSecret: simplewebapp-secret
```

## CI/CD

- `.github/workflows/ci.yaml` runs on pull requests and pushes to `main`/`develop`:
  Python lint/tests, Docker build, Helm lint/render, and Terraform formatting plus
  validation.
- `.github/workflows/deployment.yaml` is manual (`workflow_dispatch`) and deploys
  either staging or production. It expects the AWS and ECR configuration
  described in [.github/SECRETS.md](.github/SECRETS.md).

The deployment workflow uses the workflow-selected environment as a GitHub
Environment, so you can add required reviewers for production.

## Cleanup

Destroy the application releases before the cluster that hosts them:

```bash
make destroy-production
make destroy-staging
make destroy-addons
make destroy-infra
```

The ECR repositories are created with `force_delete = true` so that destroying
the infrastructure does not fail when images are present.

## Limitations and next steps

This example deliberately keeps a few things simple:

- Terraform state is local; use a remote backend for shared environments.
- The EKS public API endpoint is open by default; restrict it in real accounts.
- The chart creates a Namespace via Terraform's `helm_release`, but the chart
  itself is namespace-agnostic and uses `.Release.Namespace`.
- The LoadBalancer service uses the AWS cloud provider. For ingress, TLS, and
  advanced routing, add the AWS Load Balancer Controller and an Ingress.
- IAM policies in `terraform/aws_infra/eks.tf` are intentionally broad for a
  demo. Review and tighten them before production use.
- GitHub Actions deploys with static AWS access keys in the example; prefer
  OIDC federation for real repositories.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Security issues should follow
[SECURITY.md](SECURITY.md).

## License

MIT. See [LICENSE](LICENSE).
