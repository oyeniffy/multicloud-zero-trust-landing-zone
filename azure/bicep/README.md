# Azure Landing Zone (Bicep)

## What this deploys

- `vnet-hub-<env>` — hub VNet with Azure Firewall
- `vnet-spoke-workload-<env>` — spoke VNet, peered to hub, forced-tunnelled through the firewall via UDR
- `kv-lz-<env>-*` — Key Vault, RBAC-authorised, public access disabled
- `log-lz-<env>` — Log Analytics workspace (central sink)
- Defender for Cloud enabled for VMs and Key Vaults, exporting to the workspace
- Deny-by-default policy assignments (require tagging, enforce HTTPS)

## Deploy

```bash
az login
az account set --subscription "<your-subscription-id>"

az deployment sub create \
  --location uksouth \
  --template-file main.bicep \
  --parameters parameters/dev.bicepparam
```

## Validate without deploying

```bash
az bicep build --file main.bicep
az deployment sub what-if \
  --location uksouth \
  --template-file main.bicep \
  --parameters parameters/dev.bicepparam
```

## Conditional Access (separate step)

Conditional Access policies live outside ARM (they're a Microsoft Graph
resource). Apply the documented policy with:

```bash
../../scripts/deploy-conditional-access.sh
```

Requires the `Policy.ReadWrite.ConditionalAccess` Graph API permission on
the account/app running the script. See `modules/conditional-access.bicep`
for the full policy definition and rationale.

## Known caveats (be ready to talk about these in an interview)

- The firewall private IP used in the spoke route table
  (`spoke-vnet.bicep`) is currently hardcoded to `10.10.0.4` — in a real
  multi-environment setup this should be passed as an output from
  `hub-vnet.bicep` instead. Left explicit here so it's an obvious,
  honest simplification rather than a hidden one.
- Built-in Azure Policy definition IDs referenced in
  `policy-assignments.bicep` should be verified against your own tenant
  before `apply` — see the comment in that file.
- Deploying Azure Firewall (Standard SKU) has a real hourly cost — if
  you're running this on a personal/free-tier subscription, either swap
  it for a low-cost NVA (e.g. a routed Linux VM) or tear it down promptly
  after taking your screenshots for the writeup.
