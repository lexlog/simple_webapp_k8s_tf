# Contributing

Thanks for taking a look at this example project. Issues and pull requests are
welcome.

## Development setup

```bash
git clone https://github.com/lexlog/simple_webapp_k8s_tf.git
cd simple_webapp_k8s_tf

# Python
python3 -m venv .venv
source .venv/bin/activate
make install-dev

# Checks
make test
make lint
make validate   # requires `make init` first for Terraform validation
```

## Pull requests

- Keep changes focused and describe the motivation in the PR.
- Run `make test`, `make lint`, and `make validate` before opening a PR.
- Run `terraform fmt -recursive terraform/` after changing Terraform.
- Do not commit `.tfstate`, `.tfvars`, credentials, or real secrets.
- Update the README or chart values documentation when behavior changes.

## Reporting bugs

Open an issue with the command you ran, the expected result, and the actual
output. Redact account IDs, ARNs, IP addresses, and secret values.
