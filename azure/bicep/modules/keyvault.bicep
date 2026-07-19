// ------------------------------------------------------------
// Key Vault — RBAC-authorised (not access policies), public
// network access disabled, soft-delete + purge protection on.
// ------------------------------------------------------------

param location string
param environment string
param subnetId string
param tags object

resource keyVault 'Microsoft.KeyVault/vaults@2023-07-01' = {
  name: 'kv-lz-${environment}-${uniqueString(resourceGroup().id)}'
  location: location
  tags: tags
  properties: {
    sku: {
      family: 'A'
      name: 'standard'
    }
    tenantId: subscription().tenantId
    enableRbacAuthorization: true // Zero Trust: identity-based access, not vault access policies
    enableSoftDelete: true
    softDeleteRetentionInDays: 90
    enablePurgeProtection: true
    publicNetworkAccess: 'Disabled'
    networkAcls: {
      defaultAction: 'Deny'
      bypass: 'AzureServices'
      virtualNetworkRules: [
        {
          id: subnetId
        }
      ]
    }
  }
}

output keyVaultName string = keyVault.name
output keyVaultId string = keyVault.id
