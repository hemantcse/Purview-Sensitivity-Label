<#
.SYNOPSIS
    Microsoft Purview Sensitivity Label Inventory

.DESCRIPTION
    Read-only inventory of Purview sensitivity labels.
   
#>

$OutputFolder = Read-Host "Enter the output folder path (press Enter for current folder)"

if ([string]::IsNullOrWhiteSpace($OutputFolder)) {
    $OutputFolder = (Get-Location).Path
}

if (-not (Test-Path $OutputFolder)) {
    Write-Host "Folder does not exist. Creating: $OutputFolder" -ForegroundColor Yellow
    try {
        New-Item -Path $OutputFolder -ItemType Directory -Force -ErrorAction Stop | Out-Null
    }
    catch {
        Write-Host "Unable to create the output folder." -ForegroundColor Red
        Write-Host $_.Exception.Message -ForegroundColor Red
        Read-Host "Press Enter to close this window"
        exit
    }
}

$TimeStamp = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"
$CsvPath = Join-Path $OutputFolder "SensitivityLabels_$TimeStamp.csv"

$CsvColumns = @(
    "Label Name",
    "Priority",
    "State",
    "Label GUID",
    "Content Type",
    "Published Policy",
    "Relevant Configuration"
)

# ------------------------------------------------------------
# Install/import required module
# ------------------------------------------------------------

if (-not (Get-Module -ListAvailable -Name ExchangeOnlineManagement)) {
    Write-Host "ExchangeOnlineManagement module not found." -ForegroundColor Yellow
    Write-Host "Installing module..." -ForegroundColor Yellow

    Install-Module ExchangeOnlineManagement `
        -Scope CurrentUser `
        -Force `
        -AllowClobber
}

Import-Module ExchangeOnlineManagement

# ------------------------------------------------------------
# Connect to Microsoft Purview
# ------------------------------------------------------------

Write-Host ""
Write-Host "Connecting to Microsoft Purview..." -ForegroundColor Cyan

try {
    Connect-IPPSSession -ErrorAction Stop
}
catch {
    Write-Host "Connection failed." -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    Read-Host "Press Enter to close this window"
    exit
}

# ------------------------------------------------------------
# Get sensitivity labels
# ------------------------------------------------------------

Write-Host "Retrieving sensitivity labels..." -ForegroundColor Cyan

try {
    $Labels = @(Get-Label -IncludeDetailedLabelActions -ErrorAction Stop)
}
catch {
    Write-Host "Unable to retrieve sensitivity labels." -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    Disconnect-ExchangeOnline -Confirm:$false
    Read-Host "Press Enter to close this window"
    exit
}

# ------------------------------------------------------------
# Get label policies
# ------------------------------------------------------------

Write-Host "Retrieving label policies..." -ForegroundColor Cyan

try {
    $Policies = @(Get-LabelPolicy -ErrorAction Stop)
}
catch {
    Write-Warning "Could not retrieve label policies. Continuing without policy information."
    $Policies = @()
}

# ------------------------------------------------------------
# Build inventory
# ------------------------------------------------------------

$Inventory = @()

foreach ($Label in $Labels) {

    $State = if ($Label.Disabled -eq $true) {
        "Disabled"
    }
    else {
        "Enabled"
    }

    $ContentType = if ($Label.ContentType) {
        $Label.ContentType -join "; "
    }
    else {
        ""
    }

    $Configuration = if ($Label.LabelActions) {
        ($Label.LabelActions | Out-String).Trim()
    }
    else {
        ""
    }

    $PublishedPolicies = @(
        foreach ($Policy in $Policies) {
            if ($Policy.Labels -contains $Label.Name) {
                $Policy.Name
            }
        }
    )

    $PolicyName = if ($PublishedPolicies.Count -gt 0) {
        $PublishedPolicies -join "; "
    }
    else {
        "Not Published / Not Detected"
    }

    $Inventory += [PSCustomObject][ordered]@{
        "Label Name"             = $Label.Name
        "Priority"               = $Label.Priority
        "State"                  = $State
        "Label GUID"             = $Label.Guid
        "Content Type"           = $ContentType
        "Published Policy"       = $PolicyName
        "Relevant Configuration" = $Configuration
    }
}

# ------------------------------------------------------------
# Export CSV
# ------------------------------------------------------------

try {

    if ($Inventory.Count -eq 0) {

 
        $Header = '"' + ($CsvColumns -join '","') + '"'
        Set-Content -Path $CsvPath -Value $Header -Encoding UTF8

        Write-Host ""
        Write-Host "No sensitivity labels found in this tenant." -ForegroundColor Yellow
        Write-Host "A CSV file has been created." -ForegroundColor Yellow
    }
    else {

        $Inventory |
            Sort-Object Priority |
            Select-Object $CsvColumns |
            Export-Csv -Path $CsvPath -NoTypeInformation -Encoding UTF8

        Write-Host ""
        Write-Host "Sensitivity label inventory exported successfully." -ForegroundColor Green
    }

    Write-Host ""
    Write-Host "============================================" -ForegroundColor Green
    Write-Host "Sensitivity Label Inventory Completed" -ForegroundColor Green
    Write-Host "============================================" -ForegroundColor Green
    Write-Host "Labels Found : $($Labels.Count)"
    Write-Host "CSV File     : $CsvPath"
}
catch {
    Write-Host "CSV export failed." -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
}

# ------------------------------------------------------------
# Disconnect
# ------------------------------------------------------------

Disconnect-ExchangeOnline -Confirm:$false

Write-Host ""
Read-Host "Press Enter to close this window"
