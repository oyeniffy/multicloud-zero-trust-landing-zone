targetScope = 'subscription'

// ------------------------------------------------------------
// Multi-Cloud Zero Trust Landing Zone — Azure entry point
// Deploys: resource group, hub VNet, spoke VNet, Key Vault,
// Log Analytics workspace, Defender for Cloud enablement,
// and the deny-by-default policy assignments.
// ------------------------------------------------------------

@description('Environment name, used as a naming suffix and required tag value')
param environment string = 'dev'

@description('Azure region for all resources')
param location string = 'uksouth'

@description('Owner tag applied to every resource for cost/accountability tracking')
param owner string

@description('CostCenter tag required by this tenant management-group tagging policy')
param costCenter string = 'personal-portfolio'

@description('Address space for the hub VNet')
param hubAddressPrefix string = '10.10.0.0/22'

@description('Address space for the spoke (workload) VNet')
param spokeAddressPrefix string = '10.10.4.0/22'

var tags = {
  environment: environment
  owner: owner
  CostCenter: costCenter
  project: 'multicloud-zero-trust-landing-zone'
  managedBy: 'bicep'
}

var rgName = 'rg-landingzone-${environment}'

resource rg 'Microsoft.Resources/resourceGroups@2023-07-01' = {
  name: rgName
  location: location
  tags: tags
}

module logAnalytics 'modules/log-analytics.bicep' = {
  name: 'deploy-log-analytics'
  scope: rg
  params: {
    location: location
    environment: environment
    tags: tags
  }
}

module hubVnet 'modules/hub-vnet.bicep' = {
  name: 'deploy-hub-vnet'
  scope: rg
  params: {
    location: location
    environment: environment
    addressPrefix: hubAddressPrefix
    tags: tags
  }
}

module spokeVnet 'modules/spoke-vnet.bicep' = {
  name: 'deploy-spoke-vnet'
  scope: rg
  params: {
    location: location
    environment: environment
    addressPrefix: spokeAddressPrefix
    hubVnetId: hubVnet.outputs.vnetId
    tags: tags
  }
}

module keyVault 'modules/keyvault.bicep' = {
  name: 'deploy-keyvault'
  scope: rg
  params: {
    location: location
    environment: environment
    subnetId: spokeVnet.outputs.workloadSubnetId
    tags: tags
  }
}

module defender 'modules/defender.bicep' = {
  name: 'deploy-defender'
  params: {
    workspaceResourceId: logAnalytics.outputs.workspaceId
  }
}

// Deny-by-default policy assignments at subscription scope
module policyAssignments 'modules/policy-assignments.bicep' = {
  name: 'deploy-policy-assignments'
  params: {
    environment: environment
  }
}

output resourceGroupName string = rg.name
output hubVnetId string = hubVnet.outputs.vnetId
output spokeVnetId string = spokeVnet.outputs.vnetId
output keyVaultName string = keyVault.outputs.keyVaultName
output logAnalyticsWorkspaceId string = logAnalytics.outputs.workspaceId
