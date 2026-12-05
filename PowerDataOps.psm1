# Paths are combined, not written with "\": .NET does not read it as a separator on Linux and macOS (FullName would never match)
$assemblyLoaderPath = [System.IO.Path]::Combine($PSScriptRoot, "src", "_Internals", "AssemblyLoader.ps1");
. $assemblyLoaderPath;

# Discover and load function scripts (the assembly loader already ran)
Write-Verbose "----- LOAD FUNCTIONS -----";
$scriptFiles = @(Get-ChildItem -Path ([System.IO.Path]::Combine($PSScriptRoot, "src")) -Include "*.ps1" -Recurse | Where-Object { $_.FullName -ne $assemblyLoaderPath });
foreach ($scriptFile in $scriptFiles) {
    $scriptPath = $scriptFile.FullName;
    Write-Verbose " > Loading function file '$scriptPath'";
    try {
        . $scriptPath;
        Write-Verbose " > Loading function file '$scriptPath' => OK !";
    }
    catch {
        $errorMessage = $_.Exception.Message;
        Write-Warning "PowerDataOps: cannot load '$scriptPath', its commands are unavailable. Reason = '$errorMessage'";
    }
}

# Microsoft.PowerApps.Administration.PowerShell is loaded on demand by the admin commands (Import-XrmPowerAppsAdminModuleInternal)

# Provision dedicate appdata folder
# -WhatIf:$false: a script run as "pwsh script.ps1 -WhatIf" sets $WhatIfPreference globally, which would skip the folders
Write-Verbose "----- LOAD APPDATA FOLDER -----";
$Global:PowerDataOpsModuleFolderPath = [System.IO.Path]::Combine((Get-XrmAppDataPathInternal), "PowerDataOps");
New-Item -ItemType Directory -Path $Global:PowerDataOpsModuleFolderPath -Force -WhatIf:$false | Out-Null;
Write-Verbose " > Initialize module folder '$($Global:PowerDataOpsModuleFolderPath)' => OK !";

# Initialize tracing file
$timestamp = Get-date -format "yyyy-MM-dd -- HH-mm-ss";
New-Item -ItemType Directory -Path $Global:PowerDataOpsModuleFolderPath -Name "Logs" -Force -WhatIf:$false | Out-Null;
$Global:LogFolderPath = [System.IO.Path]::Combine($Global:PowerDataOpsModuleFolderPath, "Logs");
$Global:LogFilePath = [System.IO.Path]::Combine($Global:LogFolderPath, "$timestamp.log");

# Delete the logs of that folder older than PDO_LOG_RETENTION_DAYS days (30 by default, 0 keeps them all)
Remove-XrmOldLogsInternal -FolderPath $Global:LogFolderPath -RetentionDays $env:PDO_LOG_RETENTION_DAYS;

# Show the version being loaded (read from the manifest next to this file), then the other installed versions
$loadedVersion = (Import-PowerShellDataFile -Path ([System.IO.Path]::Combine($PSScriptRoot, "PowerDataOps.psd1"))).ModuleVersion;
Write-Host "PowerDataOps version = $loadedVersion";
$otherVersions = @(Get-Module -Name PowerDataOps -ListAvailable | Where-Object { $_.Version.ToString() -ne $loadedVersion } | ForEach-Object { $_.Version.ToString() } | Select-Object -Unique);
if ($otherVersions.Count -gt 0) {
    Write-Host "Other PowerDataOps versions installed: $($otherVersions -join ', ')" -ForegroundColor Yellow;
}
