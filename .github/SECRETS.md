# GitHub Actions configuration

The workflows need AWS credentials to build images and deploy. Configure these
under **Settings → Secrets and variables → Actions**.

## Required secrets

| Secret | Description |
| --- | --- |
| `AWS_ACCESS_KEY_ID` | Access key for the deployment IAM user/role |
| `AWS_SECRET_ACCESS_KEY` | Secret key for the deployment IAM user/role |

`AWS_ACCOUNT_ID` is no longer required by the workflows: the ECR registry is
taken from the `amazon-ecr-login` action output. You only need it when running
`make push` locally.

> Prefer GitHub OIDC instead of long-lived access keys. See
> [Configuring OpenID Connect in Amazon Web Services](https://docs.github.com/en/actions/deployment/security-hardening-your-deployments/configuring-openid-connect-in-amazon-web-services).
> The example workflows use access keys to keep the first run simple.

## Names used by the workflows

These must match `terraform/aws_infra`:

| Setting | Value |
| --- | --- |
| AWS region | `eu-west-1` |
| EKS cluster | `simple-eks-cluster` |
| Staging ECR repository | `simplewebapp-test-repo-dev` |
| Production ECR repository | `simplewebapp-test-repo-prod` |

Change them in `.github/workflows/deployment.yaml` if you rename the
infrastructure.

## Required IAM permissions

The deployment identity needs permissions for:

- ECR authorization, layer upload, and image push/pull
- EKS `DescribeCluster` and `ListClusters`
- `eks:AccessKubernetesApi` (or the equivalent `aws eks update-kubeconfig`
  permissions) for `kubectl`
- Terraform operations for the staging/production stacks. Terraform manages Helm
  releases, so it needs access to the Kubernetes API as well.

A minimal example policy for the image-push portion:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "ecr:GetAuthorizationToken"
      ],
      "Resource": "*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "ecr:BatchCheckLayerAvailability",
        "ecr:BatchGetImage",
        "ecr:CompleteLayerUpload",
        "ecr:GetDownloadUrlForLayer",
        "ecr:InitiateLayerUpload",
        "ecr:PutImage",
        "ecr:UploadLayerPart"
      ],
      "Resource": [
        "arn:aws:ecr:eu-west-1:<account-id>:repository/simplewebapp-test-repo-dev",
        "arn:aws:ecr:eu-west-1:<account-id>:repository/simplewebapp-test-repo-prod"
      ]
    }
  ]
}
```

Add the EKS and Kubernetes permissions your deployment needs on top of this.
The IAM roles created by `terraform/aws_infra` are for the cluster and nodes, not
for GitHub Actions.

## GitHub Environments

The deployment workflow uses the `staging` and `production` GitHub Environments.
Add required reviewers to `production` under **Settings → Environments** if you
want a manual approval gate.

## Terraform state

The example workflows use local Terraform state, so each run starts without the
previous state. Before using this in a shared repository, configure a remote
backend (for example S3 with DynamoDB locking) in `terraform/staging` and
`terraform/production`.

## Verifying the configuration

1. Run the **CI** workflow on a pull request.
2. Run **Deploy** manually with the `staging` environment.
3. Check the workflow logs and `kubectl get pods -n staging`.
4. Run **Deploy** with `production`, approving the environment if configured.
