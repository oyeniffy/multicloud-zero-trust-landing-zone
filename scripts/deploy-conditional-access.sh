#!/usr/bin/env bash
# ------------------------------------------------------------
# Applies the Conditional Access policy documented in
# azure/bicep/modules/conditional-access.bicep via the Microsoft
# Graph API (Conditional Access policies are not ARM resources).
#
# Requires: az CLI logged in with an account/app that has
# Policy.ReadWrite.ConditionalAccess granted.
#
# Usage: ./deploy-conditional-access.sh <break-glass-account-object-id>
# ------------------------------------------------------------
set -euo pipefail

if [ $# -ne 1 ]; then
  echo "Usage: $0 <break-glass-account-object-id>"
  exit 1
fi

BREAK_GLASS_ID="$1"

BODY=$(cat <<EOF
{
  "displayName": "Require MFA and compliant device for all users",
  "state": "enabledForReportingButNotEnforced",
  "conditions": {
    "users": {
      "includeUsers": ["All"],
      "excludeUsers": ["${BREAK_GLASS_ID}"]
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
EOF
)

echo "Applying Conditional Access policy in report-only mode..."
az rest --method POST \
  --uri "https://graph.microsoft.com/v1.0/identity/conditionalAccess/policies" \
  --headers "Content-Type=application/json" \
  --body "$BODY"

echo ""
echo "Policy created in 'enabledForReportingButNotEnforced' state."
echo "Review sign-in logs for false positives, then flip 'state' to"
echo "'enabled' via the Entra admin center before relying on it."
