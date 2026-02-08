## Description

<!-- Provide a concise summary of what this PR changes and why. -->

## Type of Change

- [ ] New infrastructure module
- [ ] Enhancement to existing module
- [ ] Bug fix (corrects a misconfiguration or unexpected behavior)
- [ ] Refactor (no functional change to provisioned resources)
- [ ] Documentation update
- [ ] CI/CD or tooling change
- [ ] Breaking change (existing resources will be destroyed/recreated)

## Affected Modules / Environments

<!-- List the modules or environments affected by this change, e.g. azure/modules/adls_gen2, aws/environments/dev -->

-

## Terraform Plan Summary

<!-- Paste or summarize the `terraform plan` output for each affected environment. -->

```
# Plan output here
```

## Checklist

- [ ] `terraform fmt -recursive` passes with no diff
- [ ] `terraform validate` passes for all affected environments
- [ ] `tfsec` reports no new high or critical findings
- [ ] `tflint` passes with no errors
- [ ] All resources include required tags (`project`, `environment`, `owner`, `managed_by`)
- [ ] No hardcoded secrets — variables or data sources are used instead
- [ ] Module documentation (`README.md`, variable descriptions) is up to date
- [ ] CHANGELOG.md is updated (if applicable)
- [ ] Reviewer has been assigned

## Additional Context

<!-- Add any screenshots, architecture diagrams, links to related issues, or other relevant context. -->
