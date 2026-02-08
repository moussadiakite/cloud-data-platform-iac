# Contributing

Thank you for your interest in contributing to this project.

## Getting Started

1. Fork the repository
2. Create a feature branch from `main`
3. Make your changes
4. Submit a pull request

## Development Requirements

- Terraform >= 1.5.0
- [tflint](https://github.com/terraform-linters/tflint)
- [tfsec](https://github.com/aquasecurity/tfsec)
- [terraform-docs](https://github.com/terraform-docs/terraform-docs)

## Code Standards

- Run `terraform fmt -recursive` before committing
- Run `terraform validate` on all modified environments
- All resources must include mandatory tags: `project`, `environment`, `owner`, `managed_by`
- Variables must have `type`, `description`, and `validation` blocks where applicable
- No hardcoded secrets — use variables or data sources
- Modules must have documented `outputs.tf`

## Pull Request Process

1. Ensure CI checks pass (validate, tflint, tfsec)
2. Update documentation if adding/modifying modules
3. Update `CHANGELOG.md` with a summary of changes
4. Request review from a maintainer

## Commit Messages

Use conventional commit format:

```
feat(azure/data_lake): add lifecycle policy for cold tier
fix(aws/networking): correct CIDR block for private subnets
docs: update module reference table
```

## Reporting Issues

Use the GitHub issue templates for bug reports and feature requests.
