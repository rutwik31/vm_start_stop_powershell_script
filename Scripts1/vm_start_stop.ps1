# ==========================
# Login Variables (FROM GITHUB SECRETS)
# ==========================

$TenantId       = $env:TENANT_ID
$ClientId       = $env:CLIENT_ID
$ClientSecret   = $env:CLIENT_SECRET
$subscriptionId = $env:SUBSCRIPTION_ID

Write-Host "`nLogging into Azure using Service Principal..." -ForegroundColor Cyan

az login --service-principal `
    --username $ClientId `
    --password $ClientSecret `
    --tenant $TenantId | Out-Null

Write-Host "Login successful!" -ForegroundColor Green

# ==========================
# Start/Stop VMs
# ==========================

# GitHub Actions will pass these dynamically
$action = $env:ACTION       # "start" or "stop"
$vmNames = $env:VM_NAMES    # example: "vm1,vm2"

$vmArray = $vmNames.Split(",") | ForEach-Object { $_.Trim() }

# Get all VMs with details
$allVMs = az vm list -d -o json | ConvertFrom-Json

foreach ($vmName in $vmArray) {
    $vmMatch = $allVMs | Where-Object { $_.name -eq $vmName }

    if (-not $vmMatch) {  
        Write-Host "❌ VM not found: $vmName"
        continue
    }

    $rgName = $vmMatch.resourceGroup
    $currentState = $vmMatch.powerState

    if ($action -eq "start") {
        if ($currentState -eq "VM running") {
            Write-Host "✅ $vmName is already running. Skipping."
        } else {
            Write-Host "▶ Starting VM: $vmName in $rgName"
            az vm start --name $vmName --resource-group $rgName
        }
    }
    elseif ($action -eq "stop") {
        if ($currentState -eq "VM deallocated") {
            Write-Host "✅ $vmName is already stopped. Skipping."
        } else {
            Write-Host "⏹ Stopping VM: $vmName in $rgName"
            az vm stop --name $vmName --resource-group $rgName
        }
    }
    else {
        Write-Host "Unknown action: $action"
    }
}

Write-Host "`nDone."
