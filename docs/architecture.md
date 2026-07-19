# Architecture

## Target state

```mermaid
flowchart TB
    subgraph Identity["Identity Plane (Zero Trust PDP)"]
        AAD[Entra ID + Conditional Access]
        SSO[AWS IAM Identity Center]
    end

    subgraph Azure["Azure Landing Zone"]
        direction TB
        MG[Management Group: Landing Zones] --> SUB[Subscription: workload-dev]
        SUB --> HUB[Hub VNet 10.10.0.0/22]
        HUB --> FW[Azure Firewall]
        HUB --> SPOKE[Spoke VNet: workload 10.10.4.0/22]
        SPOKE --> VM[Workload VM/App Service]
        SPOKE --> KV[Key Vault]
        POL[Azure Policy: deny-by-default] -.assigned to.-> SUB
        DEF[Defender for Cloud] --> LA[Log Analytics Workspace]
        VM --> LA
        FW --> LA
    end

    subgraph AWS["AWS Landing Zone"]
        direction TB
        ORG[AWS Organizations] --> ACC[Member Account: workload-dev]
        ACC --> VPC[Landing Zone VPC 10.20.0.0/16]
        VPC --> TGW[Transit Gateway]
        VPC --> WORKLOAD[Workload Subnet]
        SCP[Service Control Policies] -.attached to.-> ORG
        GD[GuardDuty] --> SH[Security Hub]
        WORKLOAD --> CT[CloudTrail]
        CT --> SH
    end

    AAD -.governs access to.-> SUB
    SSO -.governs access to.-> ACC
    LA --> SIEM[(Central Logging Sink)]
    SH --> SIEM
```

## Trust boundaries

| Boundary | Control | Enforced by |
|---|---|---|
| User → Azure resource | MFA + compliant device required | Entra ID Conditional Access |
| User → AWS resource | Short-lived SSO credentials, no static keys | IAM Identity Center permission sets |
| Any resource → deploy without approved config | Deny-by-default policy | Azure Policy / AWS SCP |
| Hub → Spoke traffic | All traffic routed through central firewall | Hub-spoke UDR / TGW route tables |
| Infra change → production | Manual approval gate | GitHub Actions environment protection rule |

## Data/traffic flow (request path)

1. User authenticates to Entra ID / AWS IdP → Conditional Access or
   permission-set policy evaluates identity + device posture.
2. If allowed, request reaches the workload in the spoke VNet / workload
   subnet.
3. All egress traffic is routed through the hub firewall (Azure) or
   inspected via Transit Gateway route tables (AWS) before leaving the
   landing zone.
4. Every resource emits logs to Log Analytics (Azure) or CloudTrail →
   Security Hub (AWS), both of which are designed to forward to a single
   external sink (e.g. Splunk, Sentinel, or a SIEM of choice) — not
   implemented in this repo, but the export configuration is stubbed in
   `azure/bicep/modules/log-analytics.bicep` and
   `aws/terraform/guardduty-security-hub.tf`.

## Before / after security posture

| Metric | Before (default subscription/account) | After (this landing zone) |
|---|---|---|
| Azure Defender for Cloud secure score | *fill in from your own deployment* | *fill in from your own deployment* |
| AWS Security Hub score | *fill in from your own deployment* | *fill in from your own deployment* |
| Public IPs on compute | Unrestricted | Denied by policy (`policies/azure-policy/deny-public-ip.json`) |
| Long-lived IAM access keys | Possible | Denied by SCP (no `iam:CreateAccessKey` outside break-glass) |
| Resources without tags | Unrestricted | Denied by policy |

> These numbers are meant to be filled in from your own deployment run —
> screenshot the Defender secure score and Security Hub score before and
> after applying the policies, and paste the real numbers here. That's the
> single most convincing thing in this repo for a hiring manager: it
> proves you actually ran it.

## Lessons learned

*(Keep this section growing as you deploy — a few worth seeding with:)*

- **Deny-by-default policy breaks things on purpose, plan for it.** The
  first time the "require tagging" Azure Policy blocked a quick test
  deployment because I forgot a tag, that was the policy doing its job —
  but it also meant local dev needs a documented tag baseline
  (`environment`, `owner`, `cost-center`) from day one, not bolted on later.
- **Terraform and Bicep have different opinions about idempotency
  failures.** Bicep's `what-if` and Terraform's `plan` don't communicate
  the same class of drift the same way — worth documenting the specific
  diff format each gives so you're not surprised in CI.
- **Cross-cloud Transit Gateway ↔ VNet peering is the part most tutorials
  skip.** If you connect the two clouds (VPN or ExpressRoute/Direct
  Connect), budget real time for BGP/route propagation debugging — this
  is usually the most interview-worthy war story in the whole project.
- **A GitHub Actions manual-approval gate is cheap insurance.** Costs one
  YAML block (`environment: production` with required reviewers) and
  demonstrates you understand infra changes shouldn't auto-apply to prod
  just because a PR merged.
