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

**Real evidence from an actual deployment against a personal Azure
subscription (July 2026):**

| Metric | Result |
|---|---|
| Resources deployed | 9 (hub VNet, spoke VNet, Azure Firewall, Key Vault, Log Analytics, NSG, route table, public IP, 3 policy assignments) |
| Policy compliance — resource group scope | **100%** (9/9 resources compliant) — includes both custom Zero Trust policies and the tenant's own layered governance policies |
| Policy compliance — subscription scope | **70%** (14/20 resources compliant) — 6 non-compliant resources correctly flagged by the report-only tag policy |
| Public IPs on compute | Denied by policy (`policies/azure-policy/deny-public-ip.json`) |
| HTTPS-only enforcement | Denied by policy (`enforce-https` assignment) |

### Resource group — all deployed resources

![Resource group overview showing 8 deployed Azure resources](images/resource-group-overview.png)

### Policy compliance — resource group scope (100%)

Every resource inside the landing zone's resource group is compliant,
including the tenant's own management-group-level policies (`TSL:
Require CostCenter tag`, `TSL: Require Owner tag`, `TSL: Allowed
locations`, etc.) layered on top of this project's custom Zero Trust
policies.

![Policy compliance at resource group scope, showing 100% (9/9) compliant](images/policy-compliance-resourcegroup-100pct.png)

### Policy compliance — subscription scope (70%)

At the subscription level, the report-only tag policy correctly
flagged 6 non-compliant resources — these are Azure's own
platform-managed resources (e.g. the auto-provisioned Security Center
workspace) that don't carry custom tags. This is expected, documented
behaviour — see the "own policy blocked own platform resource" entry
below — and is proof the policy is actually evaluating resources, not
just declared and ignored.

![Policy compliance at subscription scope, showing 70% (14/20) compliant with 6 non-compliant resources flagged](images/policy-compliance-subscription-70pct.png)

## Lessons learned

*(Real issues hit during an actual deployment against a personal Azure
subscription, in the order they happened — not hypothetical.)*

- **Enterprise tenants have governance you don't control and won't know
  about until you hit it.** The very first `what-if` check failed —
  not because of anything in this template, but because the company
  tenant this subscription lives in enforces a management-group-level
  policy requiring a `CostCenter` tag on every resource group. Fix was
  adding a `costCenter` parameter and tag. Lesson: always assume a
  real enterprise Azure environment has governance layered above
  whatever you deploy.
- **A resource-level network restriction can have a subnet-level
  dependency that isn't obvious from the resource itself.** Key Vault's
  attempt to ACL the workload subnet failed with
  `SubnetsHaveNoServiceEndpointsConfigured` — the subnet needed a
  `Microsoft.KeyVault` service endpoint explicitly added before Key
  Vault could reference it in its network ACL.
- **Deny-by-default tag policies can block Azure's own platform-managed
  resources.** Enabling Defender for Cloud auto-provisions a default
  Security Center workspace that Microsoft creates without custom tags
  — and the `require-tag` Deny policy blocked it. The built-in policy
  definition doesn't expose an `effect` parameter to soften it to
  Audit, so the fix was `enforcementMode: 'DoNotEnforce'` on the
  assignment (evaluated for compliance reporting, not blocking). This
  is a well-known real-world footgun — most organisations run tag
  policies in report-only mode for exactly this reason and reserve
  hard Deny for resource types they fully control.
- **Newly created Azure Policy assignments don't enforce immediately.**
  After a successful deploy, deliberately creating a non-compliant
  storage account (`--https-only false`) to test the `enforce-https`
  Deny policy succeeded instead of being blocked — because policy
  assignments can take up to 30 minutes to fully propagate. Easy to
  forget when testing guardrails right after `apply`; worth
  accounting for in any real rollout timeline.
- **Terraform and Bicep have different opinions about idempotency
  failures.** Bicep's `what-if` and Terraform's `plan` don't communicate
  the same class of drift the same way — worth documenting the specific
  diff format each gives so you're not surprised in CI.
- **A GitHub Actions manual-approval gate is cheap insurance.** Costs one
  YAML block (`environment: production` with required reviewers) and
  demonstrates you understand infra changes shouldn't auto-apply to prod
  just because a PR merged.
