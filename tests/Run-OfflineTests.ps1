<#
    Offline Test Runner
    Runs the test files that need no Dataverse connection: PDO_TEST_OFFLINE=1 keeps _TestConfig.ps1 from connecting and
    $Global:XrmClient empty (a section that needs the instance skips itself when it is not a ServiceClient). Used on Linux and macOS by
    .github/workflows/CrossPlatformTests.yml, and on Windows when the test host is busy.
    Usage: .\Run-OfflineTests.ps1 [-Files <relative paths>] [-ExitCode]
    -ExitCode: exit 1 when an assertion fails or a file stops on an error (for CI).
#>
param (
    [Parameter(Mandatory = $false)]
    [string[]]
    $Files = @(
        "Types/TypeHelpers.Tests.ps1",
        "Types/LabelsAndCollections.Tests.ps1",
        "Converters/ConvertTo-XrmType.Tests.ps1",
        "Utilities/Collections.Tests.ps1",
        "Utilities/Initialize-XrmPath.Tests.ps1",
        "Utilities/UtilityCommands.Tests.ps1",
        "Connection/XrmToolBoxConnection.Tests.ps1",
        "Tracing/Slack.Tests.ps1",
        "Client/ModuleLoad.Tests.ps1",
        "Client/CrossPlatform.Tests.ps1",
        "Client/ScriptBlockScope.Tests.ps1",
        "Client/ShouldProcess.Tests.ps1",
        "Client/XrmClientPropagation.Tests.ps1",
        "Client/Help.Tests.ps1"
    ),

    [Parameter(Mandatory = $false)]
    [switch]
    $ExitCode
);

$ErrorActionPreference = "Continue";
# _TestConfig.ps1 does not connect and leaves $Global:XrmClient empty; both are put back at the end
$savedClient = $Global:XrmClient;
$savedOffline = $env:PDO_TEST_OFFLINE;
$env:PDO_TEST_OFFLINE = "1";

$results = [System.Collections.Generic.List[object]]::new();
try {
    Write-Host "PowerShell $($PSVersionTable.PSVersion) on $([System.Runtime.InteropServices.RuntimeInformation]::OSDescription)" -ForegroundColor Cyan;
    foreach ($file in $Files) {
        $path = [System.IO.Path]::Combine($PSScriptRoot, $file);
        Write-Host "`n========================================" -ForegroundColor DarkCyan;
        Write-Host "  Running: $file" -ForegroundColor DarkCyan;
        Write-Host "========================================" -ForegroundColor DarkCyan;
        $fatal = $null;
        $Global:TestPass = 0;
        $Global:TestFail = 0;
        if (-not (Test-Path -LiteralPath $path)) {
            $fatal = "missing file";
        }
        else {
            try { & $path; } catch { $fatal = $_.Exception.Message; Write-Host "  [FATAL] $file`: $fatal" -ForegroundColor Red; }
        }
        $results.Add([PSCustomObject]@{ File = $file; Pass = $Global:TestPass; Fail = $Global:TestFail; Fatal = $fatal });
    }
}
finally {
    $env:PDO_TEST_OFFLINE = $savedOffline;
    $Global:XrmClient = $savedClient;
}

Write-Host "`n========================================" -ForegroundColor Cyan;
$results | Format-Table File, Pass, Fail, Fatal -AutoSize | Out-String -Width 300 | Write-Host;
$failed = @($results | Where-Object { $_.Fail -gt 0 -or $_.Fatal });
Write-Host "  Files: $($results.Count) | Assertions passed: $(($results | Measure-Object Pass -Sum).Sum) | failed: $(($results | Measure-Object Fail -Sum).Sum) | stopped: $(@($results | Where-Object Fatal).Count)" -ForegroundColor $(if ($failed.Count -eq 0) { "Green" } else { "Red" });
if ($ExitCode -and $failed.Count -gt 0) {
    exit 1;
}
