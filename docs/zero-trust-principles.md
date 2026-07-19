# Zero Trust Principles → Controls in This Repo

Zero Trust is often quoted as three principles (verify explicitly, use
least-privilege access, assume breach). This doc maps each one to the
literal file in this repo that implements it, so nothing here is aspirational.

## 1. Verify explicitly

Every access decision uses all available signals (identity, device,
location, workload sensitivity) instead of trusting network location.

| Control | Where |
|---|---|
| MFA required for all sign-ins | `azure/bicep/modules/conditional-access.bicep` (documented policy JSON, since Conditional Access is a Graph API resource — see file comments) |
| Device compliance required | Same file — `deviceComplianceRequired` grant control |
| Short-lived, scoped AWS credentials via SSO | `aws/terraform/identity-center.tf` |
| No standing IAM user access keys | Enforced by `policies/aws-scp/require-mfa.json` + `deny-root-actions.json` |

## 2. Use least-privilege access

Access is scoped to exactly what's needed, and reviewed as code (so it's
diffable and auditable), not clicked together in a console.

| Control | Where |
|---|---|
| Deny-by-default Azure Policy | `policies/azure-policy/*.json` |
| Least-privilege IAM Identity Center permission sets | `aws/terraform/identity-center.tf` |
| Service Control Policies scoping the AWS org | `policies/aws-scp/*.json` |
| Key Vault access via managed identity, not shared secrets | `azure/bicep/modules/keyvault.bicep` |

## 3. Assume breach

Design as if an attacker is already inside: minimise blast radius,
maximise visibility, and make lateral movement hard.

| Control | Where |
|---|---|
| Network segmentation (hub-spoke, NSGs, Security Groups) | `azure/bicep/modules/hub-vnet.bicep`, `spoke-vnet.bicep`; `aws/terraform/vpc.tf` |
| Centralised threat detection | `azure/bicep/modules/defender.bicep`; `aws/terraform/guardduty-security-hub.tf` |
| Centralised logging (can't tamper with logs you don't control) | `azure/bicep/modules/log-analytics.bicep`; `aws/terraform/guardduty-security-hub.tf` (CloudTrail) |
| Encryption at rest for all secrets | Key Vault (Azure) + KMS-backed resources (AWS) |

## What Zero Trust is *not*, in this repo

To be explicit for anyone reviewing this: Zero Trust here does **not**
mean "no network controls." Hub-spoke segmentation, NSGs, and Security
Groups are still deployed — they're defense in depth, not the primary
access-control mechanism. The primary mechanism is identity + policy. If
someone asks "so you don't use firewalls?" the answer is: firewalls are
still there, they're just not what the trust decision is based on.
