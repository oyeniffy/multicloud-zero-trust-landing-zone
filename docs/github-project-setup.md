# Setting Up the GitHub Project Board

A repo with real code and no visible task tracking still reads as
"dumped from a local folder." A live Project board with a real commit
history behind it reads as "this person actually manages work." Here's
how to set one up for this repo in about 10 minutes.

## 1. Create the Project

1. Go to `github.com/oyeniffy` → **Projects** tab → **New project**
2. Choose the **Board** template
3. Name it `Multi-Cloud Zero Trust Landing Zone`
4. Link it to the `multicloud-zero-trust-landing-zone` repo (Project settings → "Link a repository")

## 2. Columns

Use these four — they map directly to how infra work actually flows,
which is more convincing than a generic To Do / Doing / Done:

- **Backlog** — phases/tasks not started
- **In Progress**
- **In Review** — PR open, CI running
- **Done**

## 3. Create one issue per build phase

Create six issues in the repo (`Issues` tab → `New issue`), one per
phase from the README's Build status table. Suggested titles:

1. `Phase 1: Design & document — ADR + target-state diagram`
2. `Phase 2: Azure landing zone (Bicep) — hub-spoke, policy, Defender`
3. `Phase 3: AWS landing zone (Terraform) — VPC, TGW, GuardDuty, Security Hub`
4. `Phase 4: Zero Trust identity layer — Conditional Access + IAM Identity Center`
5. `Phase 5: CI/CD guardrails — GitHub Actions validation pipeline`
6. `Phase 6: Documentation & writeup — before/after scores, lessons learned`

For each issue body, paste the corresponding phase description from the
original project brief plus 2-3 concrete acceptance criteria, e.g. for
Phase 2:

```markdown
## Goal
Deploy hub VNet + spoke via Bicep, apply 3-5 Azure Policies, enable
Defender for Cloud and capture the initial secure score.

## Acceptance criteria
- [ ] `az deployment sub create` succeeds against a real subscription
- [ ] Deny-by-default policies block a deliberately non-compliant test resource
- [ ] Defender secure score screenshot captured and added to docs/architecture.md
```

Add each issue to the Project board (there's a button in the issue
sidebar, or drag it in from the Project view).

## 4. Use real commits to move cards

This is the part that actually matters: as you do the work, reference
the issue number in your commit messages and PRs (`git commit -m "feat:
azure landing zone bicep (closes #2)"`). GitHub will auto-move linked
issues to Done when the PR merges, so the board updates itself from real
activity instead of being manually curated — which is exactly what a
hiring manager is subconsciously checking for when they click the
Projects tab.

## 5. Optional: automation

Project → `...` menu → **Workflows** → turn on:
- "Item added to project" → set status to `Backlog`
- "Pull request merged" → set status to `Done`

This means the board reflects reality without you touching it manually
after initial setup.
