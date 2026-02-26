# Deploy-LogAnalyticsWorkspaces.ps1
# Deploys 15 Log Analytics workspaces named sentinel1 through sentinel15

param(
    [Parameter(Mandatory=$true)]
    [string]$ResourceGroupName,
    
    [Parameter(Mandatory=$false)]
    [string]$Location = "eastus",
    
    [Parameter(Mandatory=$false)]
    [int]$WorkspaceCount = 15
)

# Ensure user is logged in
$context = Get-AzContext
if (-not $context) {
    Write-Host "Not logged in to Azure. Running Connect-AzAccount..." -ForegroundColor Yellow
    Connect-AzAccount
}

Write-Host "Starting deployment of $WorkspaceCount Log Analytics workspaces..." -ForegroundColor Cyan

# Check if resource group exists, create if it doesn't
$rg = Get-AzResourceGroup -Name $ResourceGroupName -ErrorAction SilentlyContinue
if (-not $rg) {
    Write-Host "Resource group '$ResourceGroupName' not found. Creating..." -ForegroundColor Yellow
    New-AzResourceGroup -Name $ResourceGroupName -Location $Location
    Write-Host "Resource group created successfully." -ForegroundColor Green
}

# Deploy workspaces
$results = @()
for ($i = 1; $i -le $WorkspaceCount; $i++) {
    $workspaceName = "sentinel$i"
    
    Write-Host "[$i/$WorkspaceCount] Checking workspace: $workspaceName" -ForegroundColor Cyan
    
    # Check if workspace already exists
    $existingWorkspace = Get-AzOperationalInsightsWorkspace -ResourceGroupName $ResourceGroupName -Name $workspaceName -ErrorAction SilentlyContinue
    
    if ($existingWorkspace) {
        Write-Host "  Workspace '$workspaceName' already exists. Skipping..." -ForegroundColor Yellow
        $results += [PSCustomObject]@{
            WorkspaceName = $workspaceName
            Status = "Already Exists"
            ResourceId = $existingWorkspace.ResourceId
        }
    }
    else {
        Write-Host "  Creating workspace '$workspaceName'..." -ForegroundColor Green
        try {
            $workspace = New-AzOperationalInsightsWorkspace `
                -ResourceGroupName $ResourceGroupName `
                -Name $workspaceName `
                -Location $Location `
                -Sku "PerGB2018" `
                -RetentionInDays 30
            
            Write-Host "  Successfully created '$workspaceName'" -ForegroundColor Green
            $results += [PSCustomObject]@{
                WorkspaceName = $workspaceName
                Status = "Created"
                ResourceId = $workspace.ResourceId
            }
        }
        catch {
            Write-Host "  Failed to create '$workspaceName': $($_.Exception.Message)" -ForegroundColor Red
            $results += [PSCustomObject]@{
                WorkspaceName = $workspaceName
                Status = "Failed"
                ResourceId = $null
            }
        }
    }
}

Write-Host "`nDeployment Summary:" -ForegroundColor Cyan
Write-Host "===================" -ForegroundColor Cyan
$results | Format-Table -AutoSize

Write-Host "`nAll workspaces processed!" -ForegroundColor Green
Write-Host "Resource Group: $ResourceGroupName" -ForegroundColor Cyan
Write-Host "Location: $Location" -ForegroundColor Cyan

# Export results to CSV
$resultsFile = ".\workspace-deployment-results-$(Get-Date -Format 'yyyyMMdd-HHmmss').csv"
$results | Export-Csv -Path $resultsFile -NoTypeInformation
Write-Host "`nResults exported to: $resultsFile" -ForegroundColor Cyan
