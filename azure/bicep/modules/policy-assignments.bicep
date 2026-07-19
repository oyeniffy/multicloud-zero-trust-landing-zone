targetScope = 'subscription'

// ------------------------------------------------------------
// Deny-by-default policy assignments. Uses Azure's built-in
// policy definitions (IDs below) rather than redefining them —
// custom definitions are documented separately in
// /policies/azure-policy/*.json for readability, but the actual
// enforcement here uses Microsoft's maintained built-ins where
// one exists, which is the recommended practice.
// ------------------------------------------------------------

param environment string

var requireTagPolicyId = '/providers/Microsoft.Authorization/policyDefinitions/871b6d14-10aa-478d-b590-94f262ecfa99' // Require a tag on resources
var enforceHttpsPolicyId = '/providers/Microsoft.Authorization/policyDefinitions/404c3081-a854-4457-ae30-26a93ef643f9' // Secure transfer to storage accounts should be enabled

// The "deny public IP" rule doesn't have a single reliable built-in ID
// across tenants/API versions, so it's deployed as a custom policy
// definition sourced directly from the reviewable JSON in
// /policies/azure-policy/deny-public-ip.json, then assigned below.
resource denyPublicIpDefinition 'Microsoft.Authorization/policyDefinitions@2023-04-01' = {
  name: 'deny-public-ip-${environment}'
  properties: loadJsonContent('../../../policies/azure-policy/deny-public-ip.json').properties
}

resource denyPublicIpAssignment 'Microsoft.Authorization/policyAssignments@2023-04-01' = {
  name: 'deny-public-ip-${environment}'
  properties: {
    displayName: 'Deny public IP addresses on VM NICs'
    policyDefinitionId: denyPublicIpDefinition.id
    enforcementMode: 'Default'
  }
}

resource requireTagAssignment 'Microsoft.Authorization/policyAssignments@2023-04-01' = {
  name: 'require-tag-${environment}'
  properties: {
    displayName: 'Require environment tag on all resources'
    policyDefinitionId: requireTagPolicyId
    parameters: {
      tagName: {
        value: 'environment'
      }
    }
    enforcementMode: 'Default'
  }
}

resource enforceHttpsAssignment 'Microsoft.Authorization/policyAssignments@2023-04-01' = {
  name: 'enforce-https-${environment}'
  properties: {
    displayName: 'Enforce HTTPS / secure transfer'
    policyDefinitionId: enforceHttpsPolicyId
    enforcementMode: 'Default'
  }
}

// NOTE: verify the remaining built-in policy definition IDs (tag, HTTPS)
// against your own tenant (`az policy definition list --query
// "[?displayName=='...']"`) before running `apply` — built-in IDs
// occasionally change or vary by API version, and this is exactly the
// kind of thing worth catching in the `terraform/bicep validate` CI step
// rather than at apply time.

output denyPublicIpAssignmentId string = denyPublicIpAssignment.id
output tagPolicyAssignmentId string = requireTagAssignment.id
output httpsPolicyAssignmentId string = enforceHttpsAssignment.id
