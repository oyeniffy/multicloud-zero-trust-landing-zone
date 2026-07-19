# Multi-Cloud Zero Trust Landing Zone

A production-grade, Infrastructure-as-Code landing zone spanning **Azure**
and **AWS**, implementing **Zero Trust** principles — identity-first access,
network micro-segmentation, and centralised policy/logging — from day one.

This is a personal reference architecture modelled on the governance pattern
used to onboard regulated enterprise clients (banking, telecom) onto cloud.
Every module deploys real resources, every policy is enforced, and every PR
is gated by CI.

## Why this exists

Most portfolio projects are a single VM behind a security group. This one
answers the question a cloud/security engineering interviewer actually asks:
*"how do you stop day-two drift and prove least privilege across two
different clouds with two different IaC languages?"*

## Architecture

```mermaid
flowchart TB
    subgraph Azure["Azure Landing Zone"]
        MG[Management Group] --> SUB[Subscription]
        SUB --> HUB[Hub VNet]
        HUB --> SPOKE1[Spoke: Workload VNet]
        AAD[Entra ID Conditional Access] -.MFA + device compliance.-> SUB
        POL[Azure Policy - deny by default] -.enforced on.-> SUB
        DEF[Defender for Cloud] --> LA[Log Analytics Workspace]
        KV[Key Vault] --> SPOKE1
    end

    subgraph AWS["AWS Landing Zone"]
        ORG[AWS Organizations] --> ACC[Member Account]
        ACC --> VPC[Landing Zone VPC]
        VPC --> TGW[Transit Gateway]
        SSO[IAM Identity Center] -.least-priv permission sets.-> ACC
        SCP[Service Control Policies] -.enforced on.-> ORG
        GD[GuardDuty] --> SH[Security Hub]
        SH --> CT[CloudTrail]
    end

    LA --> SIEM[(Central Logging Sink)]
    SH --> SIEM
```

Full diagram, trust boundaries, and traffic flow: [`docs/architecture.md`](docs/architecture.md)

## What this demonstrates

- **Multi-cloud IaC fluency** — Terraform for AWS, Bicep for Azure (deliberately not just picking the "easy" one)
- **Zero Trust identity design** — Conditional Access + IAM Identity Center, mapped to least-privilege roles
- **Policy-as-code guardrails** — Azure Policy (deny-by-default) + AWS SCPs, version-controlled and testable
- **Centralised detection & logging** — Defender for Cloud, GuardDuty, Security Hub feeding one sink
- **CI/CD guardrails** — every PR runs `terraform validate/plan` and `bicep build`, with a manual approval gate before apply
- **Documented decision-making** — ADRs explaining *why*, not just *what*

## Repo structure

```
multicloud-zero-trust-landing-zone/
├── README.md
├── docs/
│   ├── architecture.md            # full diagrams + trust boundaries
│   ├── zero-trust-principles.md   # how each ZT pillar maps to a control
│   ├── github-project-setup.md    # how the Project board is organised
│   └── adr/
│       └── 0001-hub-spoke-vs-mesh-and-zero-trust.md
├── azure/
│   └── bicep/                     # hub-spoke VNet, Key Vault, Log Analytics, policy assignments
├── aws/
│   └── terraform/                 # Landing Zone VPC, Transit Gateway, GuardDuty, Security Hub
├── policies/
│   ├── azure-policy/              # deny-by-default Azure Policy definitions
│   └── aws-scp/                   # Service Control Policies
└── .github/workflows/
    └── iac-validate.yml           # terraform + bicep validation on every PR
```

## Build status

| Phase | Description | Status |
|---|---|---|
| 1 | Design & document (ADR, target-state diagram) | ✅ |
| 2 | Azure landing zone (Bicep: hub-spoke, policy, Defender) | ✅ |
| 3 | AWS landing zone (Terraform: VPC, TGW, GuardDuty, Security Hub) | ✅ |
| 4 | Zero Trust identity layer (Conditional Access, IAM Identity Center) | ✅ |
| 5 | CI/CD guardrails (GitHub Actions validation pipeline) | ✅ |
| 6 | Documentation & writeup (before/after scores, lessons learned) | 🔄 in progress |

Live task tracking: **[GitHub Project board](../../projects)** — see [`docs/github-project-setup.md`](docs/github-project-setup.md).

## Getting started

### Prerequisites
- Azure subscription + `az` CLI logged in, Bicep CLI installed
- AWS account + `aws` CLI configured, Terraform >= 1.6

### Deploy the Azure side
```bash
cd azure/bicep
az deployment sub create \
  --location uksouth \
  --template-file main.bicep \
  --parameters parameters/dev.bicepparam
```

### Deploy the AWS side
```bash
cd aws/terraform
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

Full walkthrough with expected outputs: see each subfolder's README.

## Lessons learned

See [`docs/architecture.md#lessons-learned`](docs/architecture.md#lessons-learned) — kept deliberately honest about what broke and what I'd do differently, because that's the part hiring managers actually read.

## License

MIT — see [LICENSE](LICENSE).
