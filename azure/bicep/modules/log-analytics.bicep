// ------------------------------------------------------------
// Log Analytics workspace — central logging sink for the Azure
// side. Diagnostic settings from the hub/spoke/firewall/Key Vault
// should all point here (wire up via `az monitor diagnostic-settings`
// or add diagnosticSettings blocks per-resource as you extend this).
// ------------------------------------------------------------

param location string
param environment string
param tags object

@description('Retention in days. 90 is a reasonable baseline for a regulated-style workload; extend as needed.')
param retentionInDays int = 90

resource workspace 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: 'log-lz-${environment}'
  location: location
  tags: tags
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: retentionInDays
    features: {
      disableLocalAuth: false
    }
  }
}

output workspaceId string = workspace.id
output workspaceName string = workspace.name
output workspaceCustomerId string = workspace.properties.customerId
