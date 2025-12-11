param(
    [Parameter(Mandatory=$true)][string]$TenantId,
    [Parameter(Mandatory=$true)][string]$ClientId,
    [Parameter(Mandatory=$true)][string]$ClientSecret,
    [Parameter(Mandatory=$true)][string]$SubscriptionId,
    [Parameter(Mandatory=$true)][ValidateSet("start","stop")][string]$Action,
    [Parameter(Mandatory=$true)][string]$VMNames
)

Write-Host "`nLogging into Azure using Service Principal..." -ForegroundColor Cyan

az login --service-principal `
    --username $ClientId `
    --password $ClientSecret `
    --tenant $TenantId | Out-Null

az account set --subscription $SubscriptionId

Write-Host "Login successful!" -ForegroundColor Green

# Process VM list
$vmArray = $VMNames.Split(",") | ForEach-Object { $_.Trim() }

$allVMs = az vm list -d -o json | ConvertFrom-Json

foreach ($vmName in $vmArray) {
    $vmMatch = $allVMs | Where-Object { $_.name -eq $vmName }

    if (-not $vmMatch) {
        Write-Host "❌ VM not found: $vmName"
        continue
    }

    $rgName = $vmMatch.resourceGroup
    $currentState = $vmMatch.powerState

    if ($Action -eq "start") {
        if ($currentState -eq "VM running") {
            Write-Host "✅ $vmName already running. Skipping."
        } else {
            Write-Host "▶ Starting VM: $vmName in $rgName"
            az vm start --name $vmName --resource-group $rgName
        }
    }

    if ($Action -eq "stop") {
        if ($currentState -eq "VM deallocated") {
            Write-Host "✅ $vmName already stopped. Skipping."
        } else {
            Write-Host "⏹ Stopping VM: $vmName in $rgName"
            az vm stop --name $vmName --resource-group $rgName --no-wait
        }
    }
}

Write-Host "`nDone."
