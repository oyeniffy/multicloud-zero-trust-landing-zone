targetScope = 'subscription'

param environment string

var requireTagPolicyId = '/providers/Microsoft.Authorization/policyDefinitions/871b6d14-10aa-478d-b590-94f262ecfa99'
var enforceHttpsPolicyId = '/providers/Microsoft.Authorization/policyDefinitions/404c3081-a854-4457-ae30-26a93ef643f9'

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
    displayName: 'Require environment tag on all resources (report-only)'
    policyDefinitionId: requireTagPolicyId
    parameters: {
      tagName: {
        value: 'environment'
      }
    }
    enforcementMode: 'DoNotEnforce'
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

output denyPublicIpAssignmentId string = denyPublicIpAssignment.id
output tagPolicyAssignmentId string = requireTagAssignment.id
output httpsPolicyAssignmentId string = enforceHttpsAssignment.id
