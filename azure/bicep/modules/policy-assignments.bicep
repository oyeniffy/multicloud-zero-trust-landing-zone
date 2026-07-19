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

// Built-in: "Not allowed resource types" is too broad for this demo;
// using the well-known specific built-ins instead.
var denyPublicIpPolicyId = '/providers/Microsoft.Authorization/policyDefinitions/83a86a26-fd1f-447c-b59d-e51f44264114' // Public IP addresses should have resource logs / restrict pattern varies by version — verify current ID in your tenant before apply
var requireTagPolicyId = '/providers/Microsoft.Authorization/policyDefinitions/871b6d14-10aa-478d-b590-94f262ecfa99' // Require a tag on resources
var enforceHttpsPolicyId = '/providers/Microsoft.Authorization/policyDefinitions/404c3081-a854-4457-ae30-26a93ef643f9' // Secure transfer to storage accounts should be enabled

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

// NOTE: verify built-in policy definition IDs against your own tenant
// (`az policy definition list --query "[?displayName=='...']"`) before
// running `apply` — built-in IDs occasionally change or vary by API
// version, and this is exactly the kind of thing worth catching in the
// `terraform/bicep validate` CI step rather than at apply time.

output tagPolicyAssignmentId string = requireTagAssignment.id
output httpsPolicyAssignmentId string = enforceHttpsAssignment.id
