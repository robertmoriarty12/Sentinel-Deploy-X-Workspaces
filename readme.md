# Deploy Log Analytics Workspaces

PowerShell script to deploy multiple Log Analytics workspaces for Microsoft Sentinel environments at scale.

## Overview

`Deploy-LogAnalyticsWorkspaces.ps1` automates the creation of multiple Log Analytics workspaces with sequential naming (`sentinel1`, `sentinel2`, etc.). The script is idempotent—it checks for existing workspaces and skips those already deployed, making it safe to re-run.

## Features

- ✅ **Batch Deployment** - Create multiple workspaces in one execution
- ✅ **Smart Detection** - Skips workspaces that already exist
- ✅ **Error Handling** - Continues deployment even if individual workspaces fail
- ✅ **Progress Tracking** - Real-time status updates for each workspace
- ✅ **Results Export** - Automatically exports deployment results to CSV
- ✅ **Auto-Authentication** - Prompts for Azure login if not already authenticated

## Prerequisites

- **PowerShell 5.1+** or **PowerShell 7+**
- **Az PowerShell Module** installed:
  ```powershell
  Install-Module -Name Az -Repository PSGallery -Force
  ```
- **Azure Subscription** with appropriate permissions:
  - `Microsoft.OperationalInsights/workspaces/write`
  - `Microsoft.Resources/resourceGroups/write` (if creating new resource group)

## Parameters

| Parameter | Required | Default | Description |
|-----------|----------|---------|-------------|
| `ResourceGroupName` | Yes | - | The Azure resource group where workspaces will be deployed |
| `Location` | No | `eastus` | Azure region for workspace deployment |
| `WorkspaceCount` | No | `15` | Number of workspaces to create |

## Usage

### Basic Usage (Default 15 Workspaces)

```powershell
.\Deploy-LogAnalyticsWorkspaces.ps1 -ResourceGroupName "sentinel-workspaces-rg"
```

Creates workspaces: `sentinel1` through `sentinel15` in East US.

### Deploy 10 Workspaces

```powershell
.\Deploy-LogAnalyticsWorkspaces.ps1 -ResourceGroupName "sentinel-workspaces-rg" -WorkspaceCount 10
```

Creates workspaces: `sentinel1` through `sentinel10`.

### Deploy to Different Region

```powershell
.\Deploy-LogAnalyticsWorkspaces.ps1 -ResourceGroupName "sentinel-workspaces-rg" -Location "westus2"
```

### Deploy Custom Count in Specific Region

```powershell
.\Deploy-LogAnalyticsWorkspaces.ps1 `
    -ResourceGroupName "sentinel-workspaces-rg" `
    -Location "westeurope" `
    -WorkspaceCount 20
```

## Workspace Configuration

Each workspace is created with the following settings:

- **SKU**: `PerGB2018` (Pay-as-you-go pricing)
- **Retention**: 30 days
- **Naming Pattern**: `sentinel{number}` (e.g., `sentinel1`, `sentinel2`)

To modify these settings, edit the `New-AzOperationalInsightsWorkspace` parameters in the script (lines 56-60).

## Output

### Console Output

The script provides real-time progress updates:

```
Starting deployment of 15 Log Analytics workspaces...
[1/15] Checking workspace: sentinel1
  Creating workspace 'sentinel1'...
  Successfully created 'sentinel1'
[2/15] Checking workspace: sentinel2
  Workspace 'sentinel2' already exists. Skipping...
...
```

### Summary Table

At completion, displays a summary table:

```
Deployment Summary:
===================
WorkspaceName  Status          ResourceId
-------------  ------          ----------
sentinel1      Created         /subscriptions/.../sentinel1
sentinel2      Already Exists  /subscriptions/.../sentinel2
sentinel3      Created         /subscriptions/.../sentinel3
```

### CSV Export

Results are automatically exported to:
```
workspace-deployment-results-{timestamp}.csv
```

Example: `workspace-deployment-results-20260213-143022.csv`

## Error Handling

The script handles common scenarios:

- **Not Logged In** - Prompts for `Connect-AzAccount`
- **Resource Group Missing** - Creates the resource group automatically
- **Workspace Already Exists** - Skips and marks as "Already Exists"
- **Deployment Failure** - Logs error and continues with remaining workspaces

## Common Scenarios

### Re-run After Partial Failure

Safe to re-run—existing workspaces are detected and skipped:

```powershell
.\Deploy-LogAnalyticsWorkspaces.ps1 -ResourceGroupName "sentinel-workspaces-rg"
```

### Add More Workspaces Later

To add workspaces beyond the initial deployment, you'll need to manually create them with `New-AzOperationalInsightsWorkspace` using a different naming pattern, or modify the script's naming logic to start from a different number.

### Verify Deployments

```powershell
# List all workspaces in resource group
Get-AzOperationalInsightsWorkspace -ResourceGroupName "sentinel-workspaces-rg" | 
    Select-Object Name, Location, Sku, RetentionInDays | 
    Format-Table
```

## Troubleshooting

### Issue: "Insufficient permissions"
**Solution**: Ensure your Azure account has Contributor or Owner role on the subscription or resource group.

### Issue: "Workspace name already in use"
**Solution**: This shouldn't occur with the default naming scheme. If it does, someone else may have created a workspace with the same name in a different region.

### Issue: Script hangs during deployment
**Solution**: Azure API calls can take time. Each workspace typically takes 30-60 seconds to create. Be patient or check Azure Portal for progress.

### Issue: Import-Module Az errors
**Solution**: Install the Az module:
```powershell
Install-Module -Name Az -Repository PSGallery -Force -AllowClobber
```

## Cost Considerations

Log Analytics workspaces use pay-as-you-go pricing (PerGB2018 SKU):

- **Base Cost**: No charge for empty workspaces
- **Ingestion**: Charged per GB ingested (first 5 GB/month free per workspace)
- **Retention**: 30-day retention included; longer retention incurs additional charges

**Important**: Creating 15 workspaces means 15 separate billing entities. Monitor data ingestion across all workspaces to manage costs.

## Cleanup

To delete all created workspaces:

```powershell
# Delete individual workspace
Remove-AzOperationalInsightsWorkspace -ResourceGroupName "sentinel-workspaces-rg" -Name "sentinel1" -Force

# Delete all workspaces in resource group
Get-AzOperationalInsightsWorkspace -ResourceGroupName "sentinel-workspaces-rg" | 
    ForEach-Object { 
        Remove-AzOperationalInsightsWorkspace -ResourceGroupName $_.ResourceGroupName -Name $_.Name -Force 
    }

# Delete entire resource group (removes all workspaces and associated resources)
Remove-AzResourceGroup -Name "sentinel-workspaces-rg" -Force
```

## Related Scripts

- For deploying Sentinel solutions to multiple workspaces, see the [MsSentinel.Scripts](https://github.com/jcoliz/MsSentinel.Scripts) repository.

## Support

For issues or questions:
1. Check the [Azure Monitor documentation](https://learn.microsoft.com/azure/azure-monitor/logs/quick-create-workspace)
2. Review the [Az.OperationalInsights module reference](https://learn.microsoft.com/powershell/module/az.operationalinsights/)
3. Open an issue in the Azure-Sentinel repository

## License

This script is part of the Azure-Sentinel repository. See the repository [LICENSE](../../LICENSE) file for details.
