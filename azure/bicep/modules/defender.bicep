targetScope = 'subscription'

// ------------------------------------------------------------
// Microsoft Defender for Cloud — enables the free foundational
// tier across relevant resource types and wires up export to
// the Log Analytics workspace.
// ------------------------------------------------------------

param workspaceResourceId string

resource defenderForServers 'Microsoft.Security/pricings@2023-01-01' = {
  name: 'VirtualMachines'
  properties: {
    pricingTier: 'Free' // switch to 'Standard' for full Defender for Servers plan
  }
}

resource defenderForKeyVaults 'Microsoft.Security/pricings@2023-01-01' = {
  name: 'KeyVaults'
  properties: {
    pricingTier: 'Free'
  }
}

resource workspaceSettings 'Microsoft.Security/workspaceSettings@2017-08-01-preview' = {
  name: 'default'
  properties: {
    workspaceId: workspaceResourceId
    scope: subscription().id
  }
}

output defenderEnabled bool = true
