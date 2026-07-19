// ------------------------------------------------------------
// NOTE: Entra ID Conditional Access policies are Microsoft Graph
// resources, not ARM/Bicep resources — they cannot be deployed
// via `az deployment`. This file documents the policy as code
// (JSON matching the Graph API schema) so it's version-controlled
// and reviewable, and ships an idempotent deployment script that
// applies it via Microsoft Graph.
//
// Deploy with: ../../scripts/deploy-conditional-access.sh
// (wraps `az rest` calls against the Graph API — see that script
// for the exact commands and required Graph API permissions:
// Policy.ReadWrite.ConditionalAccess)
// ------------------------------------------------------------

/*
Target policy definition (Graph API: /identity/conditionalAccess/policies):

{
  "displayName": "Require MFA and compliant device for all users",
  "state": "enabledForReportingButNotEnforced",  // flip to "enabled" after a report-only bake-in period
  "conditions": {
    "users": {
      "includeUsers": ["All"],
      "excludeUsers": ["<break-glass-account-object-id>"]
    },
    "applications": {
      "includeApplications": ["All"]
    }
  },
  "grantControls": {
    "operator": "AND",
    "builtInControls": ["mfa", "compliantDevice"]
  }
}

Zero Trust rationale: this is the "verify explicitly" pillar in
docs/zero-trust-principles.md — every sign-in is evaluated on identity
and device signal regardless of source network. The break-glass account
exclusion is deliberate and documented: an emergency-access account with
a long, vaulted credential exists outside Conditional Access scope so a
CA misconfiguration can never fully lock out all administrators.
*/
