# AWS Landing Zone (Terraform)

## What this deploys

- `vpc-landingzone-<env>` — VPC with public + private subnets across 2 AZs
- Transit Gateway, with private subnets force-routed through it (no direct IGW route for workload subnets)
- Default-deny security group as the workload baseline
- GuardDuty (with S3, Kubernetes audit log, and malware protection data sources)
- Security Hub with the CIS AWS Foundations Benchmark standard subscribed
- Multi-region CloudTrail, KMS-encrypted, log file validation on, writing to a public-access-blocked S3 bucket
- IAM Identity Center permission sets (least-privilege, 4-hour session duration)

## One-time prerequisite

IAM Identity Center must be enabled for your AWS Organization before
`identity-center.tf` will find an instance to attach to:

```bash
aws sso-admin list-instances   # confirm it's already enabled, or
# enable it via the IAM Identity Center console (Organizations > enable)
```

## Deploy

```bash
terraform init
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
```

## Known caveats (be ready to talk about these)

- Multi-account AWS Organizations setup (Control Tower or manual OU
  structure) is documented in `../../docs/architecture.md` but not
  provisioned by this Terraform — Control Tower is not natively
  Terraform-manageable, and a full Organizations setup needs a
  management-account context this repo doesn't assume you have handy.
  If you have a sandbox Org, extend `aws_organizations_organization` /
  `aws_organizations_account` here and note it in your writeup.
- `aws_ssoadmin_account_assignment` is left commented out because it
  needs real group/user IDs from your Identity Center directory —
  uncomment and fill in once you've created a test group.
- GuardDuty malware protection and multi-region CloudTrail both carry
  real cost at scale; fine for a short-lived personal deployment, worth
  noting the cost tradeoff in your writeup if you left it running.
