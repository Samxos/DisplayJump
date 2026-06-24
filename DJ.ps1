# Get the directory where this script is currently running
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ConfigDir = Join-Path $ScriptDir "configurations"

# Create the configurations directory if it doesn't exist yet
if (-not (Test-Path $ConfigDir)) {
    New-Item -ItemType Directory -Path $ConfigDir -Force | Out-Null
    Write-Host "Created missing configurations directory at: $ConfigDir" -ForegroundColor Yellow
}

# Find all XML files in the configurations folder
$XmlFiles = Get-ChildItem -Path $ConfigDir -Filter *.xml

# Display the menu
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "        Available Monitor Configurations      " -ForegroundColor Cyan
Write-Host "==============================================" -ForegroundColor Cyan

if ($XmlFiles.Count -eq 0) {
    Write-Host " (No saved configurations found yet) " -ForegroundColor DarkGray
} else {
    for ($i = 0; $i -lt $XmlFiles.Count; $i++) {
        Write-Host "[$($i + 1)] $($XmlFiles[$i].BaseName)" -ForegroundColor White
    }
}
Write-Host "----------------------------------------------" -ForegroundColor Cyan
Write-Host "[N] Create / Save Current Setup as New Config" -ForegroundColor Green
Write-Host "==============================================" -ForegroundColor Cyan

# Prompt user for input
$Selection = Read-Host "Select an option (Number or 'N')"
$Selection = $Selection.Trim()

# --- HANDLE NEW CONFIGURATION CREATION ---
if ($Selection -ieq 'N') {
    $NewName = Read-Host "Enter a name for your new configuration"
    $NewName = $NewName.Trim()

    if ([string]::IsNullOrWhiteSpace($NewName)) {
        Write-Host "Invalid name. Exiting script." -ForegroundColor Red
        Exit
    }

    # Clean up filename (remove spaces/invalid characters if desired, but basic validation here)
    $TargetFile = Join-Path $ConfigDir "$NewName.xml"

    # Check if file already exists to prevent accidental overwrites
    if (Test-Path $TargetFile) {
        $Overwrite = Read-Host "A configuration named '$NewName' already exists. Overwrite? (y/n)"
        if ($Overwrite -ine 'y') {
            Write-Host "Operation cancelled." -ForegroundColor Yellow
            Exit
        }
    }

    $ConfirmSave = Read-Host "Do you want to save the current display setup as '$NewName'? (y/n)"
    if ($ConfirmSave -ieq 'y') {
        Write-Host "Exporting current display configuration..." -ForegroundColor Green
        
        # Capture and export the current setup
        Get-DisplayConfig | Export-Clixml -Path $TargetFile
        
        Write-Host "Successfully saved to: ./configurations/$NewName.xml" -ForegroundColor Green
    } else {
        Write-Host "Operation cancelled." -ForegroundColor Yellow
    }
} 
# --- HANDLE LOADING AN EXISTING CONFIGURATION ---
else {
    if ($XmlFiles.Count -eq 0) {
        Write-Host "No configurations available to load. Please type 'N' next time to create one." -ForegroundColor Red
        Exit
    }

    $Index = 0

    if ([int]::TryParse($Selection, [ref]$Index) -and $Index -ge 1 -and $Index -le $XmlFiles.Count) {
        $SelectedFile = $XmlFiles[$Index - 1]
        
        Write-Host "`nApplying: $($SelectedFile.BaseName)..." -ForegroundColor Green
        
        # Run the DisplayConfig pipeline
        Import-Clixml $SelectedFile.FullName | Use-DisplayConfig -UpdateAdapterIds
        
        Write-Host "Display configuration updated successfully!" -ForegroundColor Green
    } else {
        Write-Host "`nInvalid selection. Exiting script without making changes." -ForegroundColor Red
    }
}