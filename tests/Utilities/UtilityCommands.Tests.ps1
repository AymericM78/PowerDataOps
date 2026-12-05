<#
    Integration Test: Get-XrmRegions, Add-XrmFolder, Set-XrmCredentials
    Offline: no Dataverse call. Files only in a temporary folder.
    Get-XrmRegions: region names, the same list as the completer of Add-XrmInstance -Location.
    Add-XrmFolder: creation, existing folder kept or cleaned (-CleanIfExists), relative path read from the PowerShell location (M25),
    missing parent refused, folder still created when the script runs with -WhatIf (K02: local operations carry -WhatIf:$false).
    Set-XrmCredentials: PSCredential with the login and the password (dummy values), password kept out of the verbose trace.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$rootPath = [System.IO.Path]::Combine([System.IO.Path]::GetTempPath(), (Get-TestName -Prefix "PdoUtilities"));
New-Item -ItemType Directory -Path $rootPath -Force | Out-Null;
# GetTempPath may hold the short 8.3 form of the user folder: the module returns the expanded full path
$rootFullPath = (Get-Item -LiteralPath $rootPath).FullName;

# ============================================================
# Get-XrmRegions
# ============================================================
Write-Section "Get-XrmRegions";

$regions = @(Get-XrmRegions);
Assert-Test "Twelve region names ($($regions -join ', '))" { $regions.Count -eq 12 };
Assert-Test "Strings, lower case, no duplicate" {
    @($regions | Where-Object { $_ -isnot [string] -or $_ -cne $_.ToLowerInvariant() }).Count -eq 0 -and @($regions | Select-Object -Unique).Count -eq $regions.Count;
};
Assert-Test "unitedstates, europe, france, switzerland listed" { @("unitedstates", "europe", "france", "switzerland" | Where-Object { $regions -notcontains $_ }).Count -eq 0 };

$locationCompleter = (Get-Command Add-XrmInstance).Parameters["Location"].Attributes | Where-Object { $_ -is [System.Management.Automation.ArgumentCompleterAttribute] } | Select-Object -First 1;
$completed = @(& $locationCompleter.ScriptBlock);
Assert-Test "Completer of Add-XrmInstance -Location gives the same list" { ($completed -join ",") -eq ($regions -join ",") };

# ============================================================
# Add-XrmFolder
# ============================================================
Write-Section "Add-XrmFolder";

$newFolder = Add-XrmFolder -Path $rootPath -FolderName "Exports";
$expectedFolder = [System.IO.Path]::Combine($rootFullPath, "Exports");
Assert-Test "New folder created, full path returned ($newFolder)" { $newFolder -eq $expectedFolder -and (Test-Path -LiteralPath $expectedFolder -PathType Container) };

$keptFile = [System.IO.Path]::Combine($expectedFolder, "kept.txt");
Set-Content -LiteralPath $keptFile -Value "content";
$sameFolder = Add-XrmFolder -Path $rootPath -FolderName "Exports";
Assert-Test "Existing folder without -CleanIfExists: same path, content kept" { $sameFolder -eq $expectedFolder -and (Test-Path -LiteralPath $keptFile) };

$cleanedFolder = Add-XrmFolder -Path $rootPath -FolderName "Exports" -CleanIfExists;
Assert-Test "-CleanIfExists: folder emptied and still there" {
    $cleanedFolder -eq $expectedFolder -and (Test-Path -LiteralPath $expectedFolder -PathType Container) -and @(Get-ChildItem -LiteralPath $expectedFolder -Force).Count -eq 0;
};

$cleanNewFolder = Add-XrmFolder -Path $rootPath -FolderName "Fresh" -CleanIfExists;
Assert-Test "-CleanIfExists on a folder that does not exist: created" { Test-Path -LiteralPath $cleanNewFolder -PathType Container };

Push-Location -LiteralPath $rootPath;
try {
    $relativeFolder = Add-XrmFolder -Path "." -FolderName "Relative";
}
finally {
    Pop-Location;
}
$expectedRelative = [System.IO.Path]::Combine($rootFullPath, "Relative");
Assert-Test "Relative path read from the PowerShell location, full path returned (M25) ($relativeFolder)" { $relativeFolder -eq $expectedRelative -and (Test-Path -LiteralPath $expectedRelative -PathType Container) };

$missingParentError = $null;
try { Add-XrmFolder -Path ([System.IO.Path]::Combine($rootPath, "missing")) -FolderName "Child" -ErrorAction Stop | Out-Null; } catch { $missingParentError = $_.Exception.Message; }
Assert-Test "Parent folder missing: refused by the parameter validation" { $missingParentError -like "*Path*" -and -not (Test-Path -LiteralPath ([System.IO.Path]::Combine($rootPath, "missing"))) };

# K02: "pwsh -File script.ps1 -WhatIf" sets $WhatIfPreference globally; local operations of the module carry -WhatIf:$false (conventions.md)
$probePath = [System.IO.Path]::Combine($rootPath, "probe.ps1");
Set-Content -LiteralPath $probePath -Value @'
[CmdletBinding(SupportsShouldProcess)]
param([string]$ModulePath, [string]$Root)
Import-Module $ModulePath -Force -DisableNameChecking 3>$null 6>$null | Out-Null;
$folder = Add-XrmFolder -Path $Root -FolderName "DryRun";
$cleaned = Add-XrmFolder -Path $Root -FolderName "DryRunClean" -CleanIfExists;
"PDO-RESULT:" + ([ordered]@{ WhatIf = [bool]$WhatIfPreference; Folder = $folder; Created = (Test-Path -LiteralPath $folder); CleanedFileKept = (Test-Path -LiteralPath ([System.IO.Path]::Combine($cleaned, "file.txt"))) } | ConvertTo-Json -Compress);
'@;
$dryRunCleanFolder = [System.IO.Path]::Combine($rootPath, "DryRunClean");
New-Item -ItemType Directory -Path $dryRunCleanFolder -Force | Out-Null;
Set-Content -LiteralPath ([System.IO.Path]::Combine($dryRunCleanFolder, "file.txt")) -Value "content";
$pwshPath = [System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName;
$modulePath = (Resolve-Path "$PSScriptRoot\..\..\PowerDataOps.psd1").Path;
$childAppData = [System.IO.Path]::Combine($rootPath, "appdata");
New-Item -ItemType Directory -Path $childAppData -Force | Out-Null;
$previousAppData = $env:APPDATA;
$previousRetention = $env:PDO_LOG_RETENTION_DAYS;
try {
    # The child writes its module log in the test folder, and deletes no log
    $env:APPDATA = $childAppData;
    $env:PDO_LOG_RETENTION_DAYS = "0";
    $probeOutput = & $pwshPath -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $probePath -ModulePath $modulePath -Root $rootPath -WhatIf 2>&1;
}
finally {
    $env:APPDATA = $previousAppData;
    $env:PDO_LOG_RETENTION_DAYS = $previousRetention;
}
$probeLine = @($probeOutput | Where-Object { "$_" -like "PDO-RESULT:*" }) | Select-Object -Last 1;
$probe = $(if ($probeLine) { "$probeLine".Substring("PDO-RESULT:".Length) | ConvertFrom-Json } else { $null });
if (-not $probe) { Write-Host ($probeOutput | Out-String) -ForegroundColor DarkGray; }
Assert-Test "Script run with -WhatIf: the probe saw `$WhatIfPreference set" { $null -ne $probe -and $probe.WhatIf };
Assert-Test "Script run with -WhatIf: the folder is created all the same (K02)" { $null -ne $probe -and $probe.Created };
Assert-Test "Script run with -WhatIf: -CleanIfExists empties the folder all the same (K02)" { $null -ne $probe -and -not $probe.CleanedFileKept };

# ============================================================
# Set-XrmCredentials (dummy values only)
# ============================================================
Write-Section "Set-XrmCredentials";

$dummyLogin = "pdo.test@contoso.invalid";
$dummyValue = "pdo-dummy-$([Guid]::NewGuid().ToString('N').Substring(0, 8))";
$credentials = Set-XrmCredentials -Login $dummyLogin -Password $dummyValue;
Assert-Test "PSCredential returned with the login" { $credentials -is [System.Management.Automation.PSCredential] -and $credentials.UserName -eq $dummyLogin };
Assert-Test "Password kept as a SecureString, readable back" { $credentials.Password -is [System.Security.SecureString] -and $credentials.GetNetworkCredential().Password -eq $dummyValue };

# The verbose trace masks the parameters named like a password (Trace-XrmFunction): checked on the output and on the log file
$previousLogFilePath = $Global:LogFilePath;
$traceLogPath = [System.IO.Path]::Combine($rootPath, "trace.log");
try {
    $Global:LogFilePath = $traceLogPath;
    $verboseOutput = (Set-XrmCredentials -Login $dummyLogin -Password $dummyValue -Verbose 4>&1 | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] } | ForEach-Object { $_.Message }) -join "`n";
}
finally {
    $Global:LogFilePath = $previousLogFilePath;
}
$traceLog = $(if (Test-Path -LiteralPath $traceLogPath) { Get-Content -LiteralPath $traceLogPath -Raw } else { "" });
Assert-Test "-Verbose: the login is traced, the password is not (output and log)" {
    $verboseOutput -like "*Login => $dummyLogin*" -and $verboseOutput -like "*Password => ``*``*``**" -and $verboseOutput -notlike "*$dummyValue*" -and $traceLog -notlike "*$dummyValue*";
};

# ============================================================
# Cleanup
# ============================================================
Write-Section "Cleanup";
Remove-Item -LiteralPath $rootPath -Recurse -Force -ErrorAction SilentlyContinue;
Assert-Test "Temporary folder removed" { -not (Test-Path -LiteralPath $rootPath) };

Write-TestSummary;
