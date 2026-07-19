# ADR 0001: Hub-Spoke over Mesh, and Zero Trust over Perimeter

- **Status:** Accepted
- **Date:** 2026-07-19
- **Deciders:** oyeniffy (solo project)

## Context

This landing zone needs a topology that (a) is realistic for how a
mid-size regulated enterprise (bank, telecom) would actually onboard
workloads onto cloud, and (b) is small enough for one person to build,
document, and defend in an interview.

Two decisions had to be made up front, because they shape every module
that follows:

1. Network topology: **hub-spoke** vs **full mesh**
2. Security model: **Zero Trust** vs traditional **perimeter/castle-and-moat**

## Decision 1: Hub-spoke, not mesh

### Options considered

| Option | Pros | Cons |
|---|---|---|
| Hub-spoke | Single choke point for egress/inspection, centralised firewall/NVA, matches Microsoft CAF and AWS landing zone reference architectures, easy to reason about for auditors | Hub becomes a scaling bottleneck at very large scale, single point of failure if not made HA |
| Full mesh | Lower latency between spokes, no single bottleneck | No natural inspection point, policy has to be replicated N×N, much harder to audit, doesn't match how any regulated client I've worked adjacent to actually runs cloud |

### Decision

Hub-spoke. It is the topology used by both the Microsoft Cloud Adoption
Framework landing zone and AWS's own landing zone / Control Tower
reference designs — which matters because the whole point of this project
is to demonstrate a pattern a regulated enterprise would recognise, not to
invent a novel one. Full mesh is the right call at hyperscale (hundreds of
VPCs/VNets with heavy east-west traffic), which is not this project's
problem.

A single Azure Firewall (or NVA) in the hub gives one inspection and
egress point for all spoke traffic, which is also where centralised
logging naturally attaches.

## Decision 2: Zero Trust, not perimeter

### Options considered

| Option | Pros | Cons |
|---|---|---|
| Zero Trust (identity-first, verify explicitly, least privilege, assume breach) | Matches how identity actually moves in modern cloud (users, service principals, workloads all authenticate independently of network location), degrades gracefully if the perimeter is breached | More moving parts up front (Conditional Access, permission sets, policy-as-code) |
| Perimeter / castle-and-moat | Simpler mental model, fewer components | Single breach of the perimeter (VPN, firewall rule) exposes everything behind it; doesn't reflect how identity providers and SaaS integrations actually work today |

### Decision

Zero Trust. Concretely, that means every access decision in this repo is
made on **identity + device + policy**, not on "is this connection coming
from inside the VNet/VPC":

- Azure: Entra ID Conditional Access requires MFA and a compliant device
  before any access is granted, regardless of network location.
- AWS: IAM Identity Center issues short-lived, permission-set-scoped
  credentials — no long-lived IAM user access keys anywhere in this repo.
- Both clouds: deny-by-default policy (Azure Policy / SCPs) means nothing
  is implicitly trusted just because it launched inside the landing zone.
- Network segmentation (hub-spoke, NSGs/Security Groups) is treated as
  **defense in depth**, not the primary control — it's the fallback, not
  the reason access is allowed.

## Consequences

- Every new workload spoke/VPC must register with the hub's routing and
  logging — this is enforced by the Terraform/Bicep module structure, not
  just convention.
- Conditional Access and SCP guardrails will occasionally block a
  legitimate action during development (e.g. an MFA-less service
  principal). This is treated as the system working, not a bug — see
  `docs/architecture.md#lessons-learned` for a concrete example of this
  happening during the build.
- Because there's no implicit "trusted network," every module has to be
  independently explicit about who/what can reach it. This is more
  upfront design work but is the entire point of the exercise.
