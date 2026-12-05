<#
    Integration Test: Azure DevOps build tasks not covered by SolutionsBuild (defect batch 17, S5 and S6)
    Set-XrmSolutionsVersionBuild: version and solutions checked before any change, version returned, -WhatIf.
    Set-XrmSolutionVersion: no success message after a skipped update.
    Backup-XrmSolutionsBuild: export and unpack of a temporary solution, -XrmClient keeps the global client.
    Export-, Import-, Backup-XrmSolutionsBuild: an empty solution list is refused (it did nothing and succeeded).
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$suffix = Get-Random -Minimum 10000 -Maximum 99999;
$solutionName = "pdobt$suffix";
$missingName = "pdomissing$suffix";
$root = [System.IO.Path]::Combine([System.IO.Path]::GetTempPath(), "pdo-buildtasks-$suffix");
New-Item -ItemType Directory -Path $root -Force | Out-Null;
$globalClient = $Global:XrmClient;

function Get-TestErrorMessage {
    param([scriptblock] $Block)
    try { & $Block | Out-Null; return $null; } catch { return $_.Exception.Message; }
}

function Get-TestSolutionVersion {
    return ($Global:XrmClient | Get-XrmRecord -LogicalName "solution" -AttributeName "uniquename" -Value $solutionName -Columns "version").version;
}

Write-Section "Setup";
$publisherRef = $Global:XrmClient | Add-XrmPublisher -UniqueName "pdobt$suffix" -DisplayName "PDO build tasks $suffix" -Prefix "pbt" -OptionValuePrefix (10000 + ($suffix % 89999)) -Description "Integration test publisher";
$solutionRef = $Global:XrmClient | Add-XrmSolution -UniqueName $solutionName -DisplayName "PDO build tasks $suffix" -PublisherReference $publisherRef -Version "1.0.0.0" -Description "Integration test solution";
Assert-Test "Temporary solution created" { $solutionRef -and (Get-TestSolutionVersion) -eq "1.0.0.0" };

try {
    Write-Section "Set-XrmSolutionsVersionBuild: checks before any change";
    $message = Get-TestErrorMessage { Set-XrmSolutionsVersionBuild -XrmClient $Global:XrmClient -Solutions $solutionName -Version "" -BuildId "1" -ErrorAction Stop };
    Assert-Test "No version: refused ($message)" { $message -like "No version*" };
    $message = Get-TestErrorMessage { Set-XrmSolutionsVersionBuild -XrmClient $Global:XrmClient -Solutions $solutionName -Version "1.0.0.X" -BuildId "" -ErrorAction Stop };
    Assert-Test "'X' without build Id: refused ($message)" { $message -like "*no build Id*" };
    $message = Get-TestErrorMessage { Set-XrmSolutionsVersionBuild -XrmClient $Global:XrmClient -Solutions $solutionName -Version "1.0.0.0.1" -ErrorAction Stop };
    Assert-Test "Five numbers: refused ($message)" { $message -like "*is not a version number*" };
    $message = Get-TestErrorMessage { Set-XrmSolutionsVersionBuild -XrmClient $Global:XrmClient -Solutions " , " -Version "1.0.0.1" -ErrorAction Stop };
    Assert-Test "Empty solution list: refused ($message)" { $message -like "No solution to update*" };
    $message = Get-TestErrorMessage { Set-XrmSolutionsVersionBuild -XrmClient $Global:XrmClient -Solutions "$solutionName,$missingName" -Version "1.0.0.5" -ErrorAction Stop };
    Assert-Test "Missing solution: refused, named ($message)" { $message -like "*not found*$missingName*" };
    Assert-Test "Missing solution: the other solution is unchanged" { (Get-TestSolutionVersion) -eq "1.0.0.0" };

    Write-Section "Set-XrmSolutionsVersionBuild: version set and returned";
    $expectedVersion = "2.1.$(Get-Date -Format 'yyMM').42";
    $result = Set-XrmSolutionsVersionBuild -XrmClient $Global:XrmClient -Solutions " $solutionName , " -Version "2.1.yyMM.X" -BuildId "42";
    Assert-Test "Computed version returned ($result)" { $result -eq $expectedVersion };
    Assert-Test "Version read back ($(Get-TestSolutionVersion))" { (Get-TestSolutionVersion) -eq $expectedVersion };
    Assert-Test "-XrmClient: global client unchanged" { [object]::ReferenceEquals($Global:XrmClient, $globalClient) };

    $whatIfOutput = @(Set-XrmSolutionsVersionBuild -XrmClient $Global:XrmClient -Solutions $solutionName -Version "3.0.0.0" -WhatIf 6>&1);
    Assert-Test "-WhatIf: version returned, solution unchanged" { $whatIfOutput -contains "3.0.0.0" -and (Get-TestSolutionVersion) -eq $expectedVersion };
    Assert-Test "-WhatIf: no success message from Set-XrmSolutionVersion" { -not ($whatIfOutput | Where-Object { "$_" -like "*successfully updated*" }) };

    $missingOutput = @(Set-XrmSolutionVersion -XrmClient $Global:XrmClient -SolutionUniqueName $missingName -Version "1.0.0.1" -ErrorVariable missingErrors 6>&1);
    Assert-Test "Set-XrmSolutionVersion on a missing solution: warning, no error (unchanged)" { -not $missingErrors -and ($missingOutput | Where-Object { "$_" -like "*not found*" }) };

    Write-Section "Backup-XrmSolutionsBuild";
    $message = Get-TestErrorMessage { Backup-XrmSolutionsBuild -XrmClient $Global:XrmClient -Solutions "" -UnpackPath $root -ErrorAction Stop };
    Assert-Test "Empty solution list: refused ($message)" { $message -like "No solution to back up*" };

    $unpackPath = [System.IO.Path]::Combine($root, "unpack");
    $exportPath = [System.IO.Path]::Combine($root, "export");
    New-Item -ItemType Directory -Path $exportPath -Force | Out-Null;
    $backupPaths = @(Backup-XrmSolutionsBuild -XrmClient $Global:XrmClient -Solutions " $solutionName " -UnpackPath $unpackPath -DefaultExportPath $exportPath -TimeoutInMinutes 5);
    $expectedFolder = [System.IO.Path]::Combine($unpackPath, $solutionName);
    Assert-Test "One folder returned per solution ($($backupPaths -join ', '))" { $backupPaths.Count -eq 1 -and $backupPaths[0] -eq $expectedFolder };
    Assert-Test "Solution unpacked (Other\Solution.xml)" { Test-Path ([System.IO.Path]::Combine($expectedFolder, "Other", "Solution.xml")) };
    Assert-Test "Unpacked version is the one set above" { (Get-Content -Raw ([System.IO.Path]::Combine($expectedFolder, "Other", "Solution.xml"))) -like "*<Version>$expectedVersion</Version>*" };
    Assert-Test "-XrmClient: global client unchanged" { [object]::ReferenceEquals($Global:XrmClient, $globalClient) };

    Write-Section "Export- and Import-XrmSolutionsBuild: empty list refused";
    $message = Get-TestErrorMessage { Export-XrmSolutionsBuild -XrmClient $Global:XrmClient -Solutions "" -ExportPath $exportPath -ErrorAction Stop };
    Assert-Test "Export-XrmSolutionsBuild: refused ($message)" { $message -like "No solution to export*" };
    $message = Get-TestErrorMessage { Import-XrmSolutionsBuild -XrmClient $Global:XrmClient -SolutionsImportOrder "" -ArtifactsPath $root -ErrorAction Stop };
    Assert-Test "Import-XrmSolutionsBuild: refused ($message)" { $message -like "No solution to import*" };
}
catch {
    Assert-Test "Build tasks test ran without error ($($_.Exception.Message))" { $false };
}
finally {
    Write-Section "Cleanup";
    $Global:XrmClient = $globalClient;
    try { $Global:XrmClient | Remove-XrmRecord -LogicalName "solution" -Id $solutionRef.Id; } catch { }
    try { $Global:XrmClient | Remove-XrmRecord -LogicalName "publisher" -Id $publisherRef.Id; } catch { }
    Remove-Item -Path $root -Recurse -Force -ErrorAction SilentlyContinue;
    Assert-Test "Temporary solution and folder deleted" {
        -not ($Global:XrmClient | Get-XrmRecord -LogicalName "solution" -AttributeName "uniquename" -Value $solutionName -Columns "uniquename") -and -not (Test-Path $root)
    };
}

Write-TestSummary;
