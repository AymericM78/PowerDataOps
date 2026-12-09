<#
    Integration Test: module load (known issues K02 and K06, assembly loader)
    A script run as "pwsh -File script.ps1 -WhatIf" sets $WhatIfPreference in the global scope, which the module sees while it loads and in every
    function: the aliases must still be created, the module folders too, and the log still written (K02).
    Microsoft.PowerApps.Administration.PowerShell is no longer loaded (nor installed) at import: it loads on demand, without the warning of its nested module (K06).
    Assembly loader (2.0.0.67), in PowerShell 7 and Windows PowerShell 5.1: it runs once per import, a DLL that cannot load gives a warning, and its
    resolver answers with the module's own DLLs (even when another copy was loaded first), never for an assembly the module does not ship.
    Package size (2.0.0.79, lot 16): Core no longer ships the DLLs PowerShell 7.6 provides; the loader refuses PowerShell 7.0 to 7.5 and loads from
    PowerShell the assemblies the module names in type literals (Newtonsoft.Json, System.ServiceModel.Primitives).
    Each case runs in a child process with its own APPDATA folder, with the PowerShell 7 that runs this file (run it with pwsh 7.6 to check 7.6);
    no Dataverse call.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$modulePath = (Resolve-Path "$PSScriptRoot\..\..\PowerDataOps.psd1").Path;
$workFolder = Join-Path ([System.IO.Path]::GetTempPath()) "pdo-moduleload-$([Guid]::NewGuid().ToString('N').Substring(0, 8))";
New-Item -ItemType Directory -Path $workFolder | Out-Null;
$probePath = Join-Path $workFolder "probe.ps1";
Set-Content -Path $probePath -Value @'
[CmdletBinding(SupportsShouldProcess)]
param([string]$ModulePath, [switch]$LoadAdmin, [string]$PreloadCopy, [string]$FakeVersion)
# An older PowerShell 7, as the loader sees it: the import must fail before any DLL is loaded
if ($FakeVersion) {
    $PSVersionTable.PSVersion = [System.Management.Automation.SemanticVersion]$FakeVersion;
    try {
        Import-Module $ModulePath -Force -DisableNameChecking -ErrorAction Stop 6>$null;
        $importError = $null;
    }
    catch {
        $importError = $_.Exception.Message;
    }
    "PDO-RESULT:" + ([ordered]@{ ImportError = $importError; ModuleLoaded = [bool](Get-Module -Name PowerDataOps); SdkLoaded = [bool]("Microsoft.Xrm.Sdk.Entity" -as [type]) } | ConvertTo-Json -Compress);
    return;
}
# A copy of one of the module's DLLs loaded first, as another module shipping the same dependency would
if ($PreloadCopy) {
    $null = [System.Reflection.Assembly]::LoadFile($PreloadCopy);
}
# Counts the runs of the assembly loader during the import
$loaderPath = Join-Path (Split-Path $ModulePath) "src\_Internals\AssemblyLoader.ps1";
$loaderLine = (Select-String -LiteralPath $loaderPath -Pattern '^\$Global:PowerDataOpsAssemblyPath').LineNumber;
$Global:LoaderRuns = 0;
$null = Set-PSBreakpoint -Script $loaderPath -Line $loaderLine -Action { $Global:LoaderRuns++ };
$importOutput = @(Import-Module $ModulePath -Force -DisableNameChecking 3>&1 6>$null);
Get-PSBreakpoint | Remove-PSBreakpoint -WhatIf:$false;
$result = [ordered]@{
    LoaderRuns        = $Global:LoaderRuns;
    AssemblyFolder    = $Global:PowerDataOpsAssemblyPath;
    WhatIfPreference  = [bool]$WhatIfPreference;
    RowValueAlias     = [bool](Get-Alias -Name Get-XrmRowValue -ErrorAction SilentlyContinue);
    ColumnAlias       = [bool](Get-Alias -Name New-StringColumn -ErrorAction SilentlyContinue);
    SolutionAlias     = [bool](Get-Alias -Name Remove-XrmSolution -ErrorAction SilentlyContinue);
    LogFolder         = (Test-Path -Path $Global:LogFolderPath);
    AdminModuleLoaded = [bool](Get-Module -Name Microsoft.PowerApps.Administration.PowerShell);
    ImportWarnings    = @($importOutput | Where-Object { $_ -is [System.Management.Automation.WarningRecord] } | ForEach-Object { $_.Message });
    LoadedFrom        = @([System.AppDomain]::CurrentDomain.GetAssemblies() | Where-Object { -not $_.IsDynamic -and $_.Location -like "$($Global:PowerDataOpsAssemblyPath)*" } | ForEach-Object { $_.Location });
    PSHome            = $PSHOME;
    # Type literals of the module (Set-XrmColumn, Invoke-XrmWebApiRequestInternal, Set-XrmClientTimeout), resolved right after the import
    JObjectFrom       = $(try { ("Newtonsoft.Json.Linq.JObject" -as [type]).Assembly.Location } catch { $null });
    ContextChannelFrom = $(try { ("System.ServiceModel.IContextChannel" -as [type]).Assembly.Location } catch { $null });
};
Write-HostAndLog -Message "pdo-probe-marker" 6>$null;
$result.LogWritten = (Test-Path -Path $Global:LogFilePath) -and ((Get-Content -Path $Global:LogFilePath -Raw) -match "pdo-probe-marker");
# One of the module's DLLs, asked in another version (3.1.0) than the shipped one. Not a DLL PowerShell ships too: the runtime answers with
# PowerShell's copy without asking the resolver (pwsh 7.7 ships ten Microsoft.Extensions.* 11.0, Primitives included).
$ownDll = Get-ChildItem -LiteralPath $Global:PowerDataOpsAssemblyPath -Filter "Microsoft.Extensions.*.dll" | Where-Object { -not (Test-Path -LiteralPath (Join-Path $PSHOME $_.Name)) } | Select-Object -First 1;
$result.OwnDll = $ownDll.Name;
try {
    $result.OwnResolvedFrom = [System.Reflection.Assembly]::Load("$($ownDll.BaseName), Version=3.1.0.0, Culture=neutral, PublicKeyToken=adb9793829ddae60").Location;
}
catch {
    $result.OwnResolvedFrom = "ERROR: $($_.Exception.Message)";
}
# An assembly the module does not ship, already loaded, asked in a version that does not exist (the resolver of 2.0.0.66 answered with the loaded one)
try {
    $result.ForeignResolved = [System.Reflection.Assembly]::Load("System.Management.Automation, Version=99.0.0.0, Culture=neutral, PublicKeyToken=31bf3856ad364e35").FullName;
}
catch {
    $result.ForeignResolved = $null;
}
if ($LoadAdmin) {
    $result.AdminAvailable = [bool](Get-Module -ListAvailable -Name Microsoft.PowerApps.Administration.PowerShell);
    try {
        $adminOutput = @(& (Get-Module PowerDataOps) { Import-XrmPowerAppsAdminModuleInternal } 3>&1);
        $result.AdminWarnings = @($adminOutput | Where-Object { $_ -is [System.Management.Automation.WarningRecord] } | ForEach-Object { $_.Message });
    }
    catch {
        $result.AdminError = $_.Exception.Message;
    }
    $result.AdminModuleLoadedOnDemand = [bool](Get-Module -Name Microsoft.PowerApps.Administration.PowerShell);
}
"PDO-RESULT:" + ($result | ConvertTo-Json -Compress);
'@;

# The PowerShell 7 running this file (not the pwsh of the PATH): run the file with pwsh 7.6 to check 7.6
$pwshPath = [System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName;

# Runs the probe in a child process (pwsh, or powershell.exe for Windows PowerShell 5.1) whose APPDATA is a new folder, and returns its result
function Invoke-ModuleProbe {
    param([string]$Name, [string[]]$Arguments = @(), [string]$Shell = $pwshPath)
    $appData = Join-Path $workFolder $Name;
    New-Item -ItemType Directory -Path $appData | Out-Null;
    $previousAppData = $env:APPDATA;
    try {
        $env:APPDATA = $appData;
        $output = & $Shell -NoProfile -ExecutionPolicy Bypass -File $probePath -ModulePath $modulePath @Arguments 2>&1;
    }
    finally {
        $env:APPDATA = $previousAppData;
    }
    $line = @($output | Where-Object { "$_" -like "PDO-RESULT:*" }) | Select-Object -Last 1;
    if (-not $line) {
        Write-Host ($output | Out-String) -ForegroundColor DarkGray;
        return $null;
    }
    return ("$line".Substring("PDO-RESULT:".Length) | ConvertFrom-Json);
}

# ============================================================
# K02: pwsh -File script.ps1 -WhatIf
# ============================================================
Write-Section "Module load under a global -WhatIf";

$dryRun = Invoke-ModuleProbe -Name "whatif" -Arguments @("-WhatIf");
Assert-Test "The probe ran with `$WhatIfPreference set globally (the reported case)" { $null -ne $dryRun -and $dryRun.WhatIfPreference };
Assert-Test "Aliases created: Get-XrmRowValue, New-StringColumn, Remove-XrmSolution" { $dryRun.RowValueAlias -and $dryRun.ColumnAlias -and $dryRun.SolutionAlias };
Assert-Test "Module log folder created" { $dryRun.LogFolder };
Assert-Test "Write-HostAndLog writes the log of the dry run" { $dryRun.LogWritten };

# ============================================================
# K06: admin module loaded on demand
# ============================================================
Write-Section "Microsoft.PowerApps.Administration.PowerShell on demand";

$normal = Invoke-ModuleProbe -Name "admin" -Arguments @("-LoadAdmin");
Assert-Test "Without -WhatIf: aliases and log as before" { $null -ne $normal -and -not $normal.WhatIfPreference -and $normal.RowValueAlias -and $normal.LogWritten };
Assert-Test "Import: the admin module is not loaded, no warning" { -not $normal.AdminModuleLoaded -and @($normal.ImportWarnings).Count -eq 0 };
if ($normal.AdminAvailable) {
    Assert-Test "On demand: loaded, without the 'unapproved verbs' warning" { $normal.AdminModuleLoadedOnDemand -and @($normal.AdminWarnings).Count -eq 0 -and $null -eq $normal.AdminError };
}
else {
    Assert-Test "On demand, module missing: error with the Install-Module command, nothing installed" { $normal.AdminError -like "*Install-Module -Name Microsoft.PowerApps.Administration.PowerShell*" -and -not $normal.AdminModuleLoadedOnDemand };
}

# ============================================================
# Assembly loader, in each edition (Assemblies\Core, Assemblies\Desktop)
# ============================================================
Write-Section "Assembly loader";

# The loader alone, next to a DLL that cannot load
$brokenRoot = Join-Path $workFolder "broken";
New-Item -ItemType Directory -Path "$brokenRoot\_Internals", "$brokenRoot\Assemblies\Core", "$brokenRoot\Assemblies\Desktop" | Out-Null;
Copy-Item -LiteralPath (Join-Path (Split-Path $modulePath) "src\_Internals\AssemblyLoader.ps1") -Destination "$brokenRoot\_Internals";
Set-Content -Path "$brokenRoot\Assemblies\Core\Broken.dll", "$brokenRoot\Assemblies\Desktop\Broken.dll" -Value "not an assembly";
$brokenProbePath = Join-Path $workFolder "broken-probe.ps1";
Set-Content -Path $brokenProbePath -Value 'param([string]$LoaderPath) . $LoaderPath 3>&1 | ForEach-Object { "PDO-WARNING:$_" }';

# Paths compared with the separator of the platform: "$folder\*" never matches on Linux and macOS (first run of CrossPlatformTests.yml, 2026-12-09)
$separator = [System.IO.Path]::DirectorySeparatorChar;
$shells = @($pwshPath);
if (Get-Command -Name powershell.exe -ErrorAction SilentlyContinue) {
    $shells += "powershell.exe";
}
else {
    Write-Host "  [SKIP] Windows PowerShell 5.1 not installed: Assemblies\Desktop not checked" -ForegroundColor Yellow;
}
foreach ($shell in $shells) {
    $edition = if ($shell -eq $pwshPath) { "Core" } else { "Desktop" };

    $loader = Invoke-ModuleProbe -Name "loader-$edition" -Shell $shell;
    Assert-Test "$($edition): the loader runs once per import (it also ran from the function file loop until 2.0.0.66)" { $null -ne $loader -and $loader.LoaderRuns -eq 1 };
    Assert-Test "$($edition): every DLL loads, no warning" { $null -ne $loader -and @($loader.ImportWarnings).Count -eq 0 };
    Assert-Test "$($edition): a module DLL asked in another version resolves to the shipped one ($($loader.OwnResolvedFrom))" { $null -ne $loader -and $loader.OwnResolvedFrom -like "$($loader.AssemblyFolder)$separator*" };
    Assert-Test "$($edition): an assembly the module does not ship is left to the runtime" { $null -ne $loader -and -not $loader.ForeignResolved };
    # Core is a portable build (2.0.0.69): the Windows build of a DLL (runtimes\win) replaces the portable one of the folder
    if ($null -ne $loader) {
        $platformBuilds = @(Get-ChildItem -LiteralPath ([System.IO.Path]::Combine($loader.AssemblyFolder, "runtimes", "win")) -Filter "*.dll" -ErrorAction SilentlyContinue);
        if ($edition -eq "Core" -and $platformBuilds.Count -gt 0) {
            Assert-Test "Core: the Windows builds of runtimes\win are loaded ($($platformBuilds.Count) DLLs), not the portable ones of the folder" {
                @($platformBuilds | Where-Object { $loader.LoadedFrom -contains $_.FullName -and $loader.LoadedFrom -notcontains (Join-Path $loader.AssemblyFolder $_.Name) }).Count -eq $platformBuilds.Count;
            };
        }
        elseif ($edition -eq "Core") {
            # 2.0.0.79: every DLL with a platform build was either unused or provided by PowerShell 7.6. The loader still reads runtimes for a later SDK.
            Write-Host "  [SKIP] Core ships no platform build (runtimes\win) since 2.0.0.79: runtimes not checked" -ForegroundColor Yellow;
        }
        else {
            Assert-Test "Desktop: a .NET Framework build, without runtimes folder" { $platformBuilds.Count -eq 0 -and @($loader.LoadedFrom).Count -gt 0 };
        }
        # Newtonsoft.Json and System.ServiceModel.Primitives: PowerShell's copies in Core (the module no longer ships them), the module's and the GAC's in Desktop
        if ($edition -eq "Core") {
            Assert-Test "Core: [Newtonsoft.Json.Linq.JObject] and [System.ServiceModel.IContextChannel] resolve right after the import, from PowerShell's folder ($($loader.JObjectFrom), $($loader.ContextChannelFrom))" {
                $loader.JObjectFrom -like "$($loader.PSHome)$separator*" -and $loader.ContextChannelFrom -like "$($loader.PSHome)$separator*";
            };
        }
        else {
            Assert-Test "Desktop: [Newtonsoft.Json.Linq.JObject] from the module, [System.ServiceModel.IContextChannel] from the .NET Framework" {
                $loader.JObjectFrom -like "$($loader.AssemblyFolder)\*" -and $loader.ContextChannelFrom -like "*\GAC_MSIL\System.ServiceModel\*";
            };
        }
    }

    if ($null -ne $loader) {
        $copyPath = Join-Path $workFolder "preload-$edition.dll";
        Copy-Item -LiteralPath (Join-Path $loader.AssemblyFolder $loader.OwnDll) -Destination $copyPath;
        $preloaded = Invoke-ModuleProbe -Name "preload-$edition" -Shell $shell -Arguments @("-PreloadCopy", $copyPath);
        Assert-Test "$($edition): with another copy loaded first, the module's own copy is resolved ($($preloaded.OwnResolvedFrom))" { $null -ne $preloaded -and $preloaded.OwnResolvedFrom -like "$($preloaded.AssemblyFolder)$separator*" };
    }

    $brokenOutput = & $shell -NoProfile -ExecutionPolicy Bypass -File $brokenProbePath -LoaderPath "$brokenRoot\_Internals\AssemblyLoader.ps1" 2>&1;
    Assert-Test "$($edition): a DLL that cannot load gives a warning naming it" { @($brokenOutput | Where-Object { "$_" -like "PDO-WARNING:*cannot load*Broken.dll*" }).Count -eq 1 };
}

# ============================================================
# Package size (2.0.0.79): PowerShell 7.6 minimum, DLLs provided by PowerShell not shipped
# ============================================================
Write-Section "PowerShell 7.6 minimum";

$oldPwsh = Invoke-ModuleProbe -Name "pwsh75" -Arguments @("-FakeVersion", "7.5.4");
Assert-Test "PowerShell 7.5 (simulated): the import fails with a message naming 7.6, before any SDK DLL is loaded" {
    $null -ne $oldPwsh -and $oldPwsh.ImportError -like "*requires PowerShell 7.6 or later*7.5.4*" -and -not $oldPwsh.ModuleLoaded -and -not $oldPwsh.SdkLoaded;
};
$newPwsh = Invoke-ModuleProbe -Name "pwsh76" -Arguments @("-FakeVersion", "7.6.0");
Assert-Test "PowerShell 7.6.0 (simulated): the import succeeds" { $null -ne $newPwsh -and $null -eq $newPwsh.ImportError -and $newPwsh.ModuleLoaded };

$corePath = [System.IO.Path]::Combine((Split-Path $modulePath), "src", "Assemblies", "Core");
# Provided by PowerShell 7.6 in a version at least as recent as the SDK asks (Build-Assemblies.ps1 removes them after an SDK update)
$providedByPwsh = @(
    "Newtonsoft.Json", "System.Configuration.ConfigurationManager", "System.Security.Cryptography.Pkcs", "System.Security.Cryptography.ProtectedData",
    "System.Security.Cryptography.Xml", "System.ServiceModel.Http", "System.ServiceModel.Primitives", "Microsoft.Extensions.ObjectPool"
);
$shippedProvided = @(Get-ChildItem -LiteralPath $corePath -Recurse -File -Filter "*.dll" | Where-Object { $providedByPwsh -contains $_.BaseName } | ForEach-Object { $_.Name });
Assert-Test "Core ships none of the DLLs PowerShell 7.6 provides" { $shippedProvided.Count -eq 0 };

# ============================================================
# Aliases (B31)
# ============================================================
Write-Section "Aliases module-qualified (B31)";
$moduleAliases = @(Get-Alias | Where-Object { $_.ModuleName -eq "PowerDataOps" });
$unqualified = @($moduleAliases | Where-Object { $_.Definition -notlike "PowerDataOps\*" } | ForEach-Object { "$($_.Name) -> $($_.Definition)" });
Assert-Test "Every alias of the module targets PowerDataOps\<command> ($($moduleAliases.Count) aliases; unqualified: $($unqualified -join ', '))" { $moduleAliases.Count -ge 17 -and $unqualified.Count -eq 0 };
# A function of the caller with the target's name must not win
function New-XrmStringColumn { "caller's function" }
try {
    $aliasResult = New-StringColumn -LogicalName "x_a" -SchemaName "x_A" -DisplayName "A" -MaxLength 100;
}
finally {
    Remove-Item -Path function:New-XrmStringColumn;
}
Assert-Test "New-StringColumn runs the module's command, not a caller's function of the same name" { $aliasResult -is [Microsoft.Xrm.Sdk.Metadata.StringAttributeMetadata] };

# ============================================================
# Cleanup
# ============================================================
Write-Section "Cleanup";
Remove-Item -Path $workFolder -Recurse -Force -ErrorAction SilentlyContinue;
Assert-Test "Work folder removed" { -not (Test-Path -Path $workFolder) };

Write-TestSummary;
