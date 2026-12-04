<#
    Integration Test: Invoke-XrmSolutionPackager (lot 16, package size)
    Assemblies\CoreTools only ships SolutionPackager and what it loads (16 files, 2.0.0.79): CrmSvcUtil and its dependencies were removed.
    A solution exported from the test instance is extracted, then packed again, with the shipped SolutionPackager.
    B43: SolutionPackager records its telemetry under %LOCALAPPDATA%\Microsoft\PowerAppsCli\telemetry-cache and starts pacTelemetryUpload.exe,
    which logged the refused upload next to it (the module folder). Invoke-XrmSolutionPackager turns the telemetry off (PP_TOOLS_TELEMETRY_OPTOUT)
    for the child process only, and the shipped configuration files turn the telemetry logs off.
    The telemetry part runs on a copy of CoreTools whose uploader is a stub compiled here: nothing is sent, and the control run (telemetry on)
    does not write in the module folder; the items it records are removed.
    Lot 12: a failure of SolutionPackager raises an error, -LogFilePath is used by Extract too (M23); Watch-XrmCurrentSolutionImport reads the result of
    the import of the packed solution, and stops after its timeout on a job that never completes (H19).
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$coreToolsPath = (Resolve-Path "$PSScriptRoot\..\..\src\Assemblies\CoreTools").Path;
$randomSuffix = Get-Random -Minimum 10000 -Maximum 99999;
$prefix = "pdk";
$workFolder = Join-Path ([System.IO.Path]::GetTempPath()) "pdo-solutionpackager-$randomSuffix";
New-Item -ItemType Directory -Path $workFolder | Out-Null;

# ============================================================
# Content of CoreTools
# ============================================================
Write-Section "Assemblies\CoreTools";

$expectedFiles = @(
    "LicenseTerms.docx", "Other Redistributable.txt",
    "SolutionPackager.exe", "SolutionPackager.exe.config", "SolutionPackagerLib.dll",
    "Microsoft.Deployment.Compression.dll", "Microsoft.Deployment.Compression.Cab.dll", "Newtonsoft.Json.dll",
    "Microsoft.PowerPlatform.Tooling.BatchedTelemetry.dll", "Microsoft.ApplicationInsights.dll", "System.Diagnostics.DiagnosticSource.dll",
    "System.Memory.dll", "System.Runtime.CompilerServices.Unsafe.dll", "System.ValueTuple.dll",
    "pacTelemetryUpload.exe", "pacTelemetryUpload.exe.config"
);
$shippedFiles = @(Get-ChildItem -LiteralPath $coreToolsPath -File | Where-Object { $_.Extension -ne ".log" } | ForEach-Object { $_.Name });
Assert-Test "CoreTools ships the 16 files of SolutionPackager, nothing else (no CrmSvcUtil)" {
    $shippedFiles.Count -eq $expectedFiles.Count -and @($expectedFiles | Where-Object { $shippedFiles -notcontains $_ }).Count -eq 0;
};

# ============================================================
# Setup: a solution with a web resource, exported unmanaged
# ============================================================
Write-Section "Setup";

$publisherRef = $Global:XrmClient | Add-XrmPublisher -UniqueName "pdopackager$randomSuffix" -DisplayName "PDO Packager $randomSuffix" -Prefix $prefix -OptionValuePrefix (10000 + ($randomSuffix % 89999)) -Description "Integration test publisher";
$solutionUniqueName = "pdopackagersol$randomSuffix";
$solutionRef = $Global:XrmClient | Add-XrmSolution -UniqueName $solutionUniqueName -DisplayName "PDO Packager $randomSuffix" -PublisherReference $publisherRef -Version "1.0.0.0" -Description "Integration test solution";
$scriptFolder = Join-Path $workFolder "$($prefix)_";
New-Item -ItemType Directory -Path $scriptFolder | Out-Null;
$scriptContent = "// packager $randomSuffix";
$scriptPath = Join-Path $scriptFolder "packager$randomSuffix.js";
Set-Content -Path $scriptPath -Value $scriptContent -NoNewline;
$webResourceId = $Global:XrmClient | Upsert-XrmWebResource -FilePath $scriptPath -SolutionUniqueName $solutionUniqueName;
Assert-Test "Publisher, solution and web resource created" { $null -ne $publisherRef -and $null -ne $solutionRef -and $webResourceId -is [Guid] };

$exportFolder = Join-Path $workFolder "export";
New-Item -ItemType Directory -Path $exportFolder | Out-Null;
$zipPath = Export-XrmSolution -XrmClient $Global:XrmClient -SolutionUniqueName $solutionUniqueName -ExportPath $exportFolder;
Assert-Test "Solution exported" { $zipPath -and (Test-Path -LiteralPath $zipPath) };

try {
    # ============================================================
    # Extract, then pack again, with the shipped SolutionPackager
    # ============================================================
    Write-Section "Extract and pack";

    $extractFolder = Join-Path $workFolder "extracted";
    $extractLogPath = Join-Path $workFolder "extract.log";
    $extractOutput = @(Invoke-XrmSolutionPackager -SolutionFilePath $zipPath -Action Extract -FolderPath $extractFolder -ErrorLevel Info -LogFilePath $extractLogPath);
    $extractExitCode = $LASTEXITCODE;
    $extractedSolutionXml = Join-Path $extractFolder ([System.IO.Path]::Combine("Other", "Solution.xml"));
    $extractedScripts = @(Get-ChildItem -LiteralPath (Join-Path $extractFolder "WebResources") -Recurse -File -Filter "packager$randomSuffix.js*" -ErrorAction SilentlyContinue);
    Assert-Test "Extract: exit code 0, Other\Solution.xml written" { $extractExitCode -eq 0 -and (Test-Path -LiteralPath $extractedSolutionXml) };
    Assert-Test "Extract: the web resource content is extracted" {
        @($extractedScripts | Where-Object { $_.Extension -eq ".js" -and (Get-Content -LiteralPath $_.FullName -Raw) -eq $scriptContent }).Count -eq 1;
    };
    if ($extractExitCode -ne 0) { Write-Host ($extractOutput | Out-String) -ForegroundColor DarkGray; }
    Assert-Test "Extract: -LogFilePath written (M23: Pack only before)" { Test-Path -LiteralPath $extractLogPath };

    $packedPath = Join-Path $workFolder "packed.zip";
    $packOutput = @(Invoke-XrmSolutionPackager -SolutionFilePath $packedPath -Action Pack -FolderPath $extractFolder -PackageType Unmanaged -LogFilePath (Join-Path $workFolder "pack.log"));
    $packExitCode = $LASTEXITCODE;
    Assert-Test "Pack: exit code 0, solution file written" { $packExitCode -eq 0 -and (Test-Path -LiteralPath $packedPath) };
    if ($packExitCode -ne 0) { Write-Host ($packOutput | Out-String) -ForegroundColor DarkGray; }

    Add-Type -AssemblyName System.IO.Compression.FileSystem;
    $originalEntries = @(); $packedEntries = @(); $packedUniqueName = $null;
    $archive = [System.IO.Compression.ZipFile]::OpenRead($zipPath);
    try { $originalEntries = @($archive.Entries | ForEach-Object { $_.FullName } | Sort-Object); } finally { $archive.Dispose(); }
    if (Test-Path -LiteralPath $packedPath) {
        $archive = [System.IO.Compression.ZipFile]::OpenRead($packedPath);
        try {
            $packedEntries = @($archive.Entries | ForEach-Object { $_.FullName } | Sort-Object);
            $reader = [System.IO.StreamReader]::new($archive.GetEntry("solution.xml").Open());
            try { [xml]$solutionXml = $reader.ReadToEnd(); } finally { $reader.Dispose(); }
            $packedUniqueName = $solutionXml.ImportExportXml.SolutionManifest.UniqueName;
        }
        finally { $archive.Dispose(); }
    }
    Assert-Test "Pack: same entries as the exported file ($($originalEntries.Count)), solution.xml names the solution" {
        $originalEntries.Count -gt 0 -and (Compare-Object $originalEntries $packedEntries).Count -eq 0 -and $packedUniqueName -eq $solutionUniqueName;
    };

    # ============================================================
    # M23: a failure of SolutionPackager raises an error
    # ============================================================
    Write-Section "Failure raises an error (M23)";
    $notASolutionPath = Join-Path $workFolder "notasolution.zip";
    Set-Content -Path $notASolutionPath -Value "not a solution" -NoNewline;
    $packagerError = $null;
    try {
        Invoke-XrmSolutionPackager -SolutionFilePath $notASolutionPath -Action Extract -FolderPath (Join-Path $workFolder "notextracted") | Out-Null;
    }
    catch {
        $packagerError = $_.Exception.Message;
    }
    Assert-Test "Extract of a file that is not a solution: error with the exit code ($($packagerError -split "`n" | Select-Object -First 1))" { $packagerError -like "SolutionPackager Extract of*failed (exit code *" };

    # ============================================================
    # H19: Watch-XrmCurrentSolutionImport waits between polls, stops after its timeout and reads the result
    # ============================================================
    Write-Section "Watch-XrmCurrentSolutionImport (H19)";
    Import-XrmSolution -XrmClient $Global:XrmClient -SolutionUniqueName $solutionUniqueName -SolutionFilePath $packedPath | Out-Null;
    $watched = Watch-XrmCurrentSolutionImport -XrmClient $Global:XrmClient -PollingIntervalSeconds 2 -TimeoutInMinutes 5;
    Assert-Test "Latest import job read: succeeded ($($watched.SolutionName), $($watched.Progress) %, status $($watched.Status), $($watched.Message))" {
        $null -ne $watched -and $watched.Succeeded -eq $true -and $watched.Status -in @("success", "warning") -and $watched.ImportJobId -ne [Guid]::Empty;
    };
    $watchError = $null;
    $watchStart = Get-Date;
    try {
        Watch-XrmCurrentSolutionImport -XrmClient $Global:XrmClient -ImportJobId ([Guid]::NewGuid()) -PollingIntervalSeconds 10 -TimeoutInMinutes 1 | Out-Null;
    }
    catch {
        $watchError = $_.Exception.Message;
    }
    $watchSeconds = [int]((Get-Date) - $watchStart).TotalSeconds;
    Assert-Test "Import job never completed: error after the timeout, not an endless loop ($watchSeconds s)" { $watchError -like "*not completed after 1 minutes*" -and $watchSeconds -ge 55 -and $watchSeconds -lt 120 };

    # ============================================================
    # B43: telemetry turned off for the child process only, no telemetry log in the module folder
    # ============================================================
    Write-Section "Telemetry (B43)";

    # Trace switches of the shipped configuration files (to set again after an update of CoreTools)
    [xml]$packagerConfig = Get-Content -LiteralPath (Join-Path $coreToolsPath "SolutionPackager.exe.config") -Raw;
    [xml]$uploaderConfig = Get-Content -LiteralPath (Join-Path $coreToolsPath "pacTelemetryUpload.exe.config") -Raw;
    Assert-Test "Telemetry logs off in SolutionPackager.exe.config and pacTelemetryUpload.exe.config" {
        @($packagerConfig.configuration.'system.diagnostics'.sources.source | Where-Object { $_.name -eq "Microsoft.PowerPlatform.Tooling.BatchedTelemetry" }).switchValue -eq "Off" -and
        @($uploaderConfig.configuration.'system.diagnostics'.switches.add | Where-Object { $_.name -eq "Microsoft.PowerPlatform.Tooling.BatchedTelemetry" }).value -eq "Off";
    };

    # A copy of CoreTools whose uploader is a stub: it records that it was started, and sends nothing
    $toolsCopy = Join-Path $workFolder "CoreTools";
    New-Item -ItemType Directory -Path $toolsCopy | Out-Null;
    Get-ChildItem -LiteralPath $coreToolsPath -File | Where-Object { $_.Extension -ne ".log" } | Copy-Item -Destination $toolsCopy;
    $copyExe = Join-Path $toolsCopy "SolutionPackager.exe";
    $stubSource = Join-Path $workFolder "uploader-stub.cs";
    Set-Content -Path $stubSource -Value 'class P { static void Main(string[] a) { System.IO.File.WriteAllText(System.IO.Path.Combine(System.AppDomain.CurrentDomain.BaseDirectory, "uploader-started.txt"), string.Join(" ", a)); } }';
    $compiler = Join-Path "$env:WINDIR" "Microsoft.NET\Framework64\v4.0.30319\csc.exe";
    if (Test-Path -LiteralPath $compiler) {
        & $compiler /nologo /target:exe "/out:$(Join-Path $toolsCopy 'pacTelemetryUpload.exe')" $stubSource | Out-Null;
    }
    $stubMarker = Join-Path $toolsCopy "uploader-started.txt";
    $cacheFolder = [System.IO.Path]::Combine([System.Environment]::GetFolderPath("LocalApplicationData"), "Microsoft", "PowerAppsCli", "telemetry-cache", "SolutionPackager");
    function Get-TelemetryCacheFiles { @(Get-ChildItem -LiteralPath $cacheFolder -File -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName }); }

    $previousOptOut = $env:PP_TOOLS_TELEMETRY_OPTOUT;
    try {
        if (-not (Test-Path -LiteralPath $compiler)) {
            Write-Host "  [SKIP] .NET Framework compiler not found: telemetry recording not checked" -ForegroundColor Yellow;
        }
        else {
            # Control: SolutionPackager run directly, telemetry on: it records an item and starts the uploader
            $env:PP_TOOLS_TELEMETRY_OPTOUT = $null;
            $cacheBefore = Get-TelemetryCacheFiles;
            $null = & $copyExe /action:Extract /zipfile:"$zipPath" /folder:"$(Join-Path $workFolder 'control')" /clobber /allowWrite:Yes /allowDelete:Yes /errorlevel:Error /nologo;
            Start-Sleep -Seconds 2;
            $controlRecorded = @(Get-TelemetryCacheFiles | Where-Object { $cacheBefore -notcontains $_ });
            $controlStarted = Test-Path -LiteralPath $stubMarker;
            # The control's items would be sent by the next real uploader: removed
            $controlRecorded | Remove-Item -ErrorAction SilentlyContinue;
            Remove-Item -LiteralPath $stubMarker -ErrorAction SilentlyContinue;
            Assert-Test "Telemetry on (control): an item recorded in the telemetry cache, uploader started" { $controlRecorded.Count -gt 0 -and $controlStarted };

            $cacheBefore = Get-TelemetryCacheFiles;
            $null = Invoke-XrmSolutionPackager -SolutionFilePath $zipPath -Action Extract -FolderPath (Join-Path $workFolder "optout") -SolutionPackagerExeFilePath $copyExe;
            $optOutExitCode = $LASTEXITCODE;
            Start-Sleep -Seconds 2;
            $optOutRecorded = @(Get-TelemetryCacheFiles | Where-Object { $cacheBefore -notcontains $_ });
            Assert-Test "Invoke-XrmSolutionPackager: exit code 0, nothing recorded in the telemetry cache" { $optOutExitCode -eq 0 -and $optOutRecorded.Count -eq 0 };
            # Started even when opted out (SolutionPackager 9.1.1.179): its log is off in the configuration file
            Write-Host "  [INFO] Uploader started when opted out: $(Test-Path -LiteralPath $stubMarker)" -ForegroundColor DarkGray;
        }
        Assert-Test "PP_TOOLS_TELEMETRY_OPTOUT not left in the session" { -not (Test-Path -Path "Env:PP_TOOLS_TELEMETRY_OPTOUT") };

        # A value set by the caller is kept
        $env:PP_TOOLS_TELEMETRY_OPTOUT = "1";
        $null = Invoke-XrmSolutionPackager -SolutionFilePath $zipPath -Action Extract -FolderPath (Join-Path $workFolder "caller") -SolutionPackagerExeFilePath $copyExe;
        Assert-Test "PP_TOOLS_TELEMETRY_OPTOUT set by the caller is kept" { $env:PP_TOOLS_TELEMETRY_OPTOUT -eq "1" };
    }
    finally {
        $env:PP_TOOLS_TELEMETRY_OPTOUT = $previousOptOut;
    }
}
finally {
    # ============================================================
    # Cleanup
    # ============================================================
    Write-Section "Cleanup";
    try { Uninstall-XrmSolution -XrmClient $Global:XrmClient -SolutionUniqueName $solutionUniqueName -IfExists | Out-Null; } catch { Write-Host "  Cleanup of solution: $($_.Exception.Message)" -ForegroundColor Yellow; }
    if ($webResourceId -is [Guid]) { try { $Global:XrmClient | Remove-XrmRecord -LogicalName "webresource" -Id $webResourceId; } catch { Write-Host "  Cleanup of web resource: $($_.Exception.Message)" -ForegroundColor Yellow; } }
    if ($publisherRef) { try { $Global:XrmClient | Remove-XrmRecord -LogicalName "publisher" -Id $publisherRef.Id; } catch { Write-Host "  Cleanup of publisher: $($_.Exception.Message)" -ForegroundColor Yellow; } }
    Remove-Item -LiteralPath $workFolder -Recurse -Force -ErrorAction SilentlyContinue;
    Assert-Test "Solution and publisher removed, work folder removed" {
        -not (Test-XrmSolution -XrmClient $Global:XrmClient -SolutionUniqueName $solutionUniqueName) -and -not (Test-Path -LiteralPath $workFolder);
    };
}

Write-TestSummary;
