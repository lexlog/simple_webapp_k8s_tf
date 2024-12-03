# Security Policy

## Reporting a vulnerability

Please do not open a public issue for security problems. Report them privately
through GitHub's **Security → Report a vulnerability** feature for this
repository, or contact the repository owner directly.

Include enough detail to reproduce the issue: affected files or versions, steps
to reproduce, and the potential impact. Please allow time for a fix before
public disclosure.

## Scope

This repository is an educational example. It includes intentionally broad IAM
policies and example placeholder secrets. Do not deploy it to production
without reviewing:

- IAM permissions and trust policies
- EKS API endpoint exposure
- Secret management (prefer an external secret manager)
- Terraform state storage and access
- Network ingress/egress rules
