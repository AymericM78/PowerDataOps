<#
    Integration Test: Linux and macOS support (2.0.0.69)
    Checked from Windows, without Dataverse call:
    - the module folder does not depend on APPDATA, which Linux and macOS lack (a child pwsh without APPDATA);
    - src reads neither $env:TEMP nor $env:APPDATA (except Get-XrmAppDataPathInternal), and writes no "$variable\path" outside the
      Windows-only commands: .NET does not read "\" as a separator on Linux and macOS;
    - the Windows-only commands raise an error naming the feature;
    - a relative path is read from the PowerShell location, not from the folder of the process (M25, 2.0.0.77): static check on the
      path parameters handed to .NET, Resolve-XrmPathInternal, and three commands run after a Push-Location (one exports a web resource).
    The display check of the interactive sign-in is in Client\Connection.Tests.ps1, the platform builds of Assemblies\Core in Client\ModuleLoad.Tests.ps1.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$moduleScope = Get-Module PowerDataOps;
$modulePath = (Resolve-Path "$PSScriptRoot\..\..\PowerDataOps.psd1").Path;
$srcPath = Join-Path (Split-Path $modulePath) "src";

# ============================================================
# Module folder without APPDATA
# ============================================================
Write-Section "Module folder without APPDATA (Linux, macOS)";

$command = "Import-Module '$modulePath' -DisableNameChecking 6>`$null | Out-Null; 'PDO-RESULT:' + (@{ ModuleFolder = `$Global:PowerDataOpsModuleFolderPath; LogFolder = `$Global:LogFolderPath; ApplicationData = [System.Environment]::GetFolderPath('ApplicationData') } | ConvertTo-Json -Compress)";
$previousAppData = $env:APPDATA;
try {
    $env:APPDATA = $null;
    $output = & pwsh -NoProfile -Command $command 2>&1;
}
finally {
    $env:APPDATA = $previousAppData;
}
$resultLine = @($output | Where-Object { "$_" -like "PDO-RESULT:*" }) | Select-Object -Last 1;
$probe = if ($resultLine) { "$resultLine".Substring("PDO-RESULT:".Length) | ConvertFrom-Json } else { $null };
if (-not $probe) {
    Write-Host ($output | Out-String) -ForegroundColor DarkGray;
}
Assert-Test "Module folder in the user's application data folder, not a relative path ($($probe.ModuleFolder))" {
    $null -ne $probe -and [System.IO.Path]::IsPathRooted($probe.ModuleFolder) -and $probe.ModuleFolder -eq [System.IO.Path]::Combine($probe.ApplicationData, "PowerDataOps");
};
Assert-Test "Log folder created there" { $null -ne $probe -and (Test-Path -LiteralPath $probe.LogFolder) };
# APPDATA set here: Linux and macOS have none (first run of CrossPlatformTests.yml, 2026-12-09)
$previousAppData = $env:APPDATA;
$appDataStandIn = [System.IO.Path]::Combine([System.IO.Path]::GetTempPath(), "pdo-appdata-$([Guid]::NewGuid().ToString('N').Substring(0, 8))");
try {
    $env:APPDATA = $appDataStandIn;
    $withAppData = & $moduleScope { Get-XrmAppDataPathInternal };
}
finally {
    $env:APPDATA = $previousAppData;
}
Assert-Test "With APPDATA: APPDATA, as before ($withAppData)" { $withAppData -eq $appDataStandIn };

# ============================================================
# Static checks
# ============================================================
Write-Section "Static checks on src";

# Windows-only commands, guarded by Assert-XrmWindowsInternal: their Windows paths stay
$windowsOnlyFiles = @("Export-XrmConnectionToBrowser.ps1", "BrowserManager.ps1");
$environmentReads = [System.Collections.Generic.List[string]]::new();
$backslashPaths = [System.Collections.Generic.List[string]]::new();
foreach ($file in Get-ChildItem -LiteralPath $srcPath -Recurse -Filter "*.ps1") {
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$null, [ref]$null);
    foreach ($variable in $ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.VariableExpressionAst] }, $true)) {
        if ($variable.VariablePath.UserPath -match '^env:(TEMP|TMP|APPDATA)$' -and $file.Name -ne "Get-XrmAppDataPathInternal.ps1") {
            $environmentReads.Add("$($file.Name):$($variable.Extent.StartLineNumber) $($variable.Extent.Text)");
        }
    }
    if ($windowsOnlyFiles -contains $file.Name) {
        continue;
    }
    foreach ($string in $ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.ExpandableStringExpressionAst] }, $true)) {
        if ($string.Value -match '\$(\w+|\{[^}]+\}|env:\w+|\([^)]*\))\\[\w.$]') {
            $backslashPaths.Add("$($file.Name):$($string.Extent.StartLineNumber) $($string.Extent.Text)");
        }
    }
}
Assert-Test "No `$env:TEMP / `$env:APPDATA read (use [System.IO.Path]::GetTempPath() and Get-XrmAppDataPathInternal)" { $environmentReads.Count -eq 0 };
$environmentReads | ForEach-Object { Write-Host "    $_" -ForegroundColor DarkGray };
Assert-Test "No path written as `"`$variable\...`" (use [System.IO.Path]::Combine or Join-Path)" { $backslashPaths.Count -eq 0 };
$backslashPaths | ForEach-Object { Write-Host "    $_" -ForegroundColor DarkGray };

# A path parameter handed to a .NET method or to New-Object is resolved first: .NET reads a relative path from the folder of
# the process, not from the PowerShell location (M25). Methods that only split the text are not counted.
$textOnlyMethods = @("GetFileName", "GetExtension", "GetFileNameWithoutExtension");
$unresolvedPaths = [System.Collections.Generic.List[string]]::new();
foreach ($file in Get-ChildItem -LiteralPath $srcPath -Recurse -Filter "*.ps1" | Where-Object { $_.FullName -notmatch '[\\/]_Internals[\\/]' }) {
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$null, [ref]$null);
    foreach ($function in $ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true)) {
        if (-not $function.Body.ParamBlock) {
            continue;
        }
        $pathParameters = $function.Body.ParamBlock.Parameters | Where-Object { $_.Name.VariablePath.UserPath -match '(Path|Folder|File|Directory)$' -and $_.StaticType -ne [switch] } | ForEach-Object { $_.Name.VariablePath.UserPath };
        foreach ($parameterName in $pathParameters) {
            $handedToDotNet = $function.Body.FindAll({
                    param($node)
                    if ($node -isnot [System.Management.Automation.Language.VariableExpressionAst] -or $node.VariablePath.UserPath -ne $parameterName) {
                        return $false;
                    }
                    for ($parent = $node.Parent; $parent; $parent = $parent.Parent) {
                        if ($parent -is [System.Management.Automation.Language.InvokeMemberExpressionAst] -and $parent.Arguments -and $textOnlyMethods -notcontains $parent.Member.Extent.Text) {
                            if (@($parent.Arguments | Where-Object { $_.Extent.StartOffset -le $node.Extent.StartOffset -and $_.Extent.EndOffset -ge $node.Extent.EndOffset }).Count -gt 0) {
                                return $true;
                            }
                        }
                        if ($parent -is [System.Management.Automation.Language.CommandAst] -and $parent.GetCommandName() -eq "New-Object") {
                            return $true;
                        }
                    }
                    return $false;
                }, $true);
            if (@($handedToDotNet).Count -eq 0) {
                continue;
            }
            $resolved = $function.Body.FindAll({
                    param($node)
                    $node -is [System.Management.Automation.Language.AssignmentStatementAst] -and $node.Left.Extent.Text -eq "`$$parameterName" -and $node.Right.Extent.Text -match '^Resolve-XrmPathInternal\b';
                }, $true);
            if (@($resolved).Count -eq 0) {
                $unresolvedPaths.Add("$($function.Name) -$($parameterName):$(@($handedToDotNet)[0].Extent.StartLineNumber)");
            }
        }
    }
}
Assert-Test "Path parameters handed to .NET are resolved with Resolve-XrmPathInternal (M25)" { $unresolvedPaths.Count -eq 0 };
$unresolvedPaths | ForEach-Object { Write-Host "    $_" -ForegroundColor DarkGray };

# ============================================================
# Relative paths (M25)
# ============================================================
Write-Section "Relative paths: from the PowerShell location, not from the folder of the process (M25)";

$workFolder = [System.IO.Path]::Combine([System.IO.Path]::GetTempPath(), "pdo-m25-" + [Guid]::NewGuid().ToString("N").Substring(0, 8));
New-Item -ItemType Directory -Path $workFolder -Force | Out-Null;
Push-Location -LiteralPath $workFolder;
try {
    Assert-Test "Precondition: the folder of the process is not the PowerShell location" { [System.Environment]::CurrentDirectory.TrimEnd('\', '/') -ne $workFolder };

    $resolvedRelative = & $moduleScope { Resolve-XrmPathInternal -Path ([System.IO.Path]::Combine("a", "..", "b")) };
    $resolvedHome = & $moduleScope { Resolve-XrmPathInternal -Path "~" };
    $resolvedAbsolute = & $moduleScope { Resolve-XrmPathInternal -Path ([System.IO.Path]::GetTempPath()) };
    Assert-Test "Resolve-XrmPathInternal: relative path from the location, '..' removed ($resolvedRelative)" { $resolvedRelative -eq [System.IO.Path]::Combine($workFolder, "b") };
    Assert-Test "Resolve-XrmPathInternal: ~ is the home folder" { $resolvedHome.TrimEnd('\', '/') -eq $HOME.TrimEnd('\', '/') };
    Assert-Test "Resolve-XrmPathInternal: absolute path unchanged" { $resolvedAbsolute -eq [System.IO.Path]::GetTempPath() };
    Push-Location Env:;
    try {
        $resolvedFromEnv = & $moduleScope { Resolve-XrmPathInternal -Path "c" };
    }
    finally {
        Pop-Location;
    }
    Assert-Test "Resolve-XrmPathInternal: location on another provider (Env:), from the last folder ($resolvedFromEnv)" { $resolvedFromEnv -eq [System.IO.Path]::Combine($workFolder, "c") };

    $createdFolder = Initialize-XrmPath -Path ([System.IO.Path]::Combine("m25", "sub"));
    Assert-Test "Initialize-XrmPath: folder created under the location, full path returned ($createdFolder)" {
        $createdFolder -eq [System.IO.Path]::Combine($workFolder, "m25", "sub") -and (Test-Path -LiteralPath $createdFolder -PathType Container);
    };
    [System.IO.File]::WriteAllText([System.IO.Path]::Combine($workFolder, "m25.txt"), "M25");
    Assert-Test "Get-XrmBase64: relative file read from the location" { (Get-XrmBase64 -FilePath "m25.txt") -eq [System.Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes("M25")) };

    # Live: a web resource written under the location (skipped offline, Run-OfflineTests.ps1)
    $webResource = $null;
    if ($Global:XrmClient -is [Microsoft.PowerPlatform.Dataverse.Client.ServiceClient]) {
        $webResourceQuery = New-XrmQueryExpression -LogicalName "webresource" -Columns "name" -TopCount 1 | Add-XrmQueryCondition -Field "webresourcetype" -Condition Equal -Values 3;
        $webResource = @($Global:XrmClient | Get-XrmMultipleRecords -Query $webResourceQuery) | Select-Object -First 1;
    }
    if ($Global:XrmClient -isnot [Microsoft.PowerPlatform.Dataverse.Client.ServiceClient]) {
        Write-Host "  [SKIP] offline: Export-XrmWebResource -OutputPath not checked" -ForegroundColor Yellow;
    }
    elseif ($webResource) {
        $exportedPath = $Global:XrmClient | Export-XrmWebResource -Id $webResource.Id -OutputPath "export";
        Assert-Test "Export-XrmWebResource -OutputPath relative: file written under the location ($exportedPath)" {
            "$exportedPath".StartsWith([System.IO.Path]::Combine($workFolder, "export")) -and (Test-Path -LiteralPath $exportedPath -PathType Leaf);
        };
    }
    else {
        Write-Host "  [SKIP] No JavaScript web resource on the instance" -ForegroundColor Yellow;
    }
}
finally {
    Pop-Location;
    Remove-Item -LiteralPath $workFolder -Recurse -Force -ErrorAction SilentlyContinue;
}

# ============================================================
# Windows-only commands
# ============================================================
Write-Section "Windows-only commands";

Assert-Test "Windows: no error" { $null -eq (& $moduleScope { Assert-XrmWindowsInternal -Feature "Excel automation (COM)" -Platform Win32NT }) };
$errorMessage = $null;
try {
    & $moduleScope { Assert-XrmWindowsInternal -Feature "SolutionPackager.exe (.NET Framework)" -Alternative "Use pac solution unpack." -Platform Unix };
}
catch {
    $errorMessage = $_.Exception.Message;
}
Assert-Test "Linux, macOS: error naming the feature and the alternative" { $errorMessage -eq "SolutionPackager.exe (.NET Framework) is only available on Windows. Use pac solution unpack." };
$guardedCommands = @("Read-XrmExcelSheet", "Write-XrmExcelSheet", "Export-XrmConnectionToBrowser", "Invoke-XrmSolutionPackager");
Assert-Test "Guarded: $($guardedCommands -join ', ')" {
    @($guardedCommands | Where-Object { (Get-Command -Name $_ -Module PowerDataOps).ScriptBlock.ToString() -match 'Assert-XrmWindowsInternal' }).Count -eq $guardedCommands.Count;
};

Write-TestSummary;
