<#
    Integration Test: managed solution lifecycle
    Start-XrmSolutionUpgrade: a holding solution (Import-XrmSolution -Upgrade) is promoted by DeleteAndPromote; a component left
    out of the new version is deleted only then.
    Clear-XrmActiveCustomizations: the unmanaged (active) layer of a managed web resource is removed.
    Get-XrmSolutionHistory: the imports and the upgrade of the test solution are listed, latest first.
    Clear-XrmSolutions: Select-XrmSolutions (Out-GridView) is replaced in the module scope by a stand-in that returns the test
    solution only, so the command runs unattended; outside an interactive session it fails before showing the grid.
    Setup: an unmanaged solution is exported managed (1.0, then 1.1 without W1), then deleted with its components, so that the
    managed import creates them.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$suffix = Get-Random -Minimum 10000 -Maximum 99999;
$letters = -join ((1..3) | ForEach-Object { [char](Get-Random -Minimum 97 -Maximum 123) });
$prefix = "pdu$letters";
$publisherUniqueName = "pdoupg$suffix";
$solutionName = "pdoupgsol$suffix";
$holdingName = "$($solutionName)_Upgrade";
$root = [System.IO.Path]::Combine([System.IO.Path]::GetTempPath(), "pdo-upgrade-$suffix");
$drop10 = [System.IO.Path]::Combine($root, "drop10");
$drop11 = [System.IO.Path]::Combine($root, "drop11");
foreach ($folder in $drop10, $drop11) { New-Item -ItemType Directory -Path $folder -Force | Out-Null; }

$webResourceNames = @{
    W1 = "$($prefix)_/upg$suffix/w1.js";
    W2 = "$($prefix)_/upg$suffix/w2.js";
};
$originalContent = @{
    W1 = "// W1 version 1.0";
    W2 = "// W2 version 1.0";
};
$selectCommandBackup = $null;

function ConvertTo-TestContent([string] $Text) {
    return [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($Text));
}

function Get-TestWebResource([string] $Name) {
    return $Global:XrmClient | Get-XrmRecord -LogicalName "webresource" -AttributeName "name" -Value $Name -Columns "name", "content" -IfExists;
}

function Get-TestWebResourceText([string] $Name) {
    $webResource = Get-TestWebResource -Name $Name;
    if (-not $webResource -or [string]::IsNullOrEmpty($webResource.content)) { return $null; }
    return [System.Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($webResource.content));
}

function Get-TestSolutionState([string] $UniqueName) {
    $solution = $Global:XrmClient | Get-XrmRecord -LogicalName "solution" -AttributeName "uniquename" -Value $UniqueName -Columns "version", "ismanaged" -IfExists;
    if (-not $solution) { return $null; }
    return "$($solution.version) managed=$($solution | Get-XrmRowValue -Name 'ismanaged')";
}

try {
    # ============================================================
    # Setup: unmanaged solution, managed exports 1.0 and 1.1
    # ============================================================
    Write-Section "Setup - managed exports 1.0 and 1.1";

    $webResourceType = Get-XrmSolutionComponentType -XrmClient $Global:XrmClient -LogicalName "webresource";
    $publisherRef = Upsert-XrmPublisher -XrmClient $Global:XrmClient -UniqueName $publisherUniqueName -DisplayName "PDO upgrade $suffix" -Prefix $prefix -OptionValuePrefix (10000 + ($suffix % 89999));
    Upsert-XrmSolution -XrmClient $Global:XrmClient -UniqueName $solutionName -DisplayName "PDO upgrade $suffix" -PublisherReference $publisherRef -Version "1.0.0.0" | Out-Null;
    $setupIds = @{};
    foreach ($key in "W1", "W2") {
        $setupIds[$key] = $Global:XrmClient | Add-XrmRecord -Record (New-XrmEntity -LogicalName "webresource" -Attributes @{
                name            = $webResourceNames[$key];
                displayname     = $webResourceNames[$key];
                webresourcetype = (New-XrmOptionSetValue -Value 3);
                content         = (ConvertTo-TestContent -Text $originalContent[$key]);
            });
        $Global:XrmClient | Add-XrmSolutionComponent -SolutionUniqueName $solutionName -ComponentId $setupIds[$key] -ComponentType $webResourceType | Out-Null;
    }
    $file10 = Export-XrmSolution -XrmClient $Global:XrmClient -SolutionUniqueName $solutionName -Managed $true -ExportPath $drop10;

    # 1.1: W1 left out
    $Global:XrmClient | Remove-XrmSolutionComponent -SolutionUniqueName $solutionName -ComponentId $setupIds.W1 -ComponentType $webResourceType | Out-Null;
    Upsert-XrmSolution -XrmClient $Global:XrmClient -UniqueName $solutionName -Version "1.1.0.0" | Out-Null;
    $file11 = Export-XrmSolution -XrmClient $Global:XrmClient -SolutionUniqueName $solutionName -Managed $true -ExportPath $drop11;
    Assert-Test "Managed exports written (1.0 and 1.1)" { (Test-Path $file10) -and (Test-Path $file11) };

    # The managed import must create the components: remove the unmanaged solution and the web resources
    Uninstall-XrmSolution -XrmClient $Global:XrmClient -SolutionUniqueName $solutionName | Out-Null;
    foreach ($id in $setupIds.Values) { $Global:XrmClient | Remove-XrmRecord -LogicalName "webresource" -Id $id; }
    Assert-Test "Unmanaged solution and web resources removed" {
        -not (Test-XrmSolution -XrmClient $Global:XrmClient -SolutionUniqueName $solutionName) -and $null -eq (Get-TestWebResource -Name $webResourceNames.W1) -and $null -eq (Get-TestWebResource -Name $webResourceNames.W2);
    };

    # ============================================================
    # Managed import 1.0
    # ============================================================
    Write-Section "Import-XrmSolution - managed 1.0";

    Import-XrmSolution -XrmClient $Global:XrmClient -SolutionUniqueName $solutionName -SolutionFilePath $file10;
    Assert-Test "1.0 imported managed, W1 and W2 created ($(Get-TestSolutionState -UniqueName $solutionName))" {
        (Get-TestSolutionState -UniqueName $solutionName) -eq "1.0.0.0 managed=True" -and
        (Get-TestWebResourceText -Name $webResourceNames.W1) -eq $originalContent.W1 -and (Get-TestWebResourceText -Name $webResourceNames.W2) -eq $originalContent.W2;
    };
    $w1 = Get-TestWebResource -Name $webResourceNames.W1;
    $w2 = Get-TestWebResource -Name $webResourceNames.W2;

    # ============================================================
    # Clear-XrmActiveCustomizations
    # ============================================================
    Write-Section "Clear-XrmActiveCustomizations";

    $changedContent = "// W2 changed in the active layer";
    $Global:XrmClient | Update-XrmRecord -Record (New-XrmEntity -LogicalName "webresource" -Id $w2.Id -Attributes @{ content = (ConvertTo-TestContent -Text $changedContent) }) | Out-Null;
    Publish-XrmComponent -XrmClient $Global:XrmClient -ComponentName "webresource" -ComponentId $w2.Id | Out-Null;
    Assert-Test "W2 changed and published over the managed layer" { (Get-TestWebResourceText -Name $webResourceNames.W2) -eq $changedContent };
    $customizedBefore = Test-XrmComponentCustomization -XrmClient $Global:XrmClient -ComponentId $w2.Id -SolutionComponentName "WebResource";
    Assert-Test "Test-XrmComponentCustomization: W2 has an active layer" { $customizedBefore -eq $true };

    $clearWhatIfErrors = $null;
    $clearWhatIfOutput = Clear-XrmActiveCustomizations -XrmClient $Global:XrmClient -SolutionUniqueName $solutionName -WhatIf -ErrorVariable clearWhatIfErrors *>&1 | Out-String;
    Assert-Test "-WhatIf (default component types): W2 kept as changed, no error" {
        (Get-TestWebResourceText -Name $webResourceNames.W2) -eq $changedContent -and $clearWhatIfErrors.Count -eq 0;
    };

    $clearErrors = $null;
    $clearOutput = Clear-XrmActiveCustomizations -XrmClient $Global:XrmClient -SolutionUniqueName $solutionName -ComponentTypes $webResourceType -ErrorVariable clearErrors *>&1 | Out-String -Width 400;
    $w2AfterClear = Get-TestWebResourceText -Name $webResourceNames.W2;
    Assert-Test "W2 back to its managed content ('$w2AfterClear')" { $w2AfterClear -eq $originalContent.W2 };
    Assert-Test "W1 (no active layer) unchanged" { (Get-TestWebResourceText -Name $webResourceNames.W1) -eq $originalContent.W1 };
    Assert-Test "No warning for W2, no error$(if ($clearOutput -match 'Clear-XrmActiveCustomizations:.*') { ": $($Matches[0])" })" {
        $clearErrors.Count -eq 0 -and $clearOutput -notmatch "Clear-XrmActiveCustomizations:.*$($w2.Id)";
    };
    $customizedAfter = Test-XrmComponentCustomization -XrmClient $Global:XrmClient -ComponentId $w2.Id -SolutionComponentName "WebResource";
    Assert-Test "Test-XrmComponentCustomization: no active layer left on W2" { $customizedAfter -eq $false };

    # ============================================================
    # Start-XrmSolutionUpgrade without holding solution
    # ============================================================
    Write-Section "Start-XrmSolutionUpgrade - no holding solution";

    $noHoldingError = $null;
    try { Start-XrmSolutionUpgrade -XrmClient $Global:XrmClient -SolutionUniqueName $solutionName -ErrorAction Stop; } catch { $noHoldingError = $_.Exception.Message; }
    Assert-Test "Error raised, solution unchanged ($noHoldingError)" {
        -not [string]::IsNullOrWhiteSpace($noHoldingError) -and (Get-TestSolutionState -UniqueName $solutionName) -eq "1.0.0.0 managed=True" -and $null -ne (Get-TestWebResource -Name $webResourceNames.W1);
    };

    # ============================================================
    # Holding solution 1.1
    # ============================================================
    Write-Section "Import-XrmSolution -Upgrade (holding solution)";

    Import-XrmSolution -XrmClient $Global:XrmClient -SolutionUniqueName $solutionName -SolutionFilePath $file11 -Upgrade $true;
    Assert-Test "Holding solution $holdingName imported ($(Get-TestSolutionState -UniqueName $holdingName)), base still 1.0" {
        (Get-TestSolutionState -UniqueName $holdingName) -eq "1.1.0.0 managed=True" -and (Get-TestSolutionState -UniqueName $solutionName) -eq "1.0.0.0 managed=True";
    };
    Assert-Test "W1, left out of 1.1, not deleted before the upgrade" { $null -ne (Get-TestWebResource -Name $webResourceNames.W1) };

    $upgradeWhatIfErrors = $null;
    $upgradeWhatIfOutput = Start-XrmSolutionUpgrade -XrmClient $Global:XrmClient -SolutionUniqueName $solutionName -WhatIf -ErrorVariable upgradeWhatIfErrors;
    Assert-Test "-WhatIf: nothing returned, holding solution and W1 kept, no error" {
        $null -eq $upgradeWhatIfOutput -and $upgradeWhatIfErrors.Count -eq 0 -and
        (Test-XrmSolution -XrmClient $Global:XrmClient -SolutionUniqueName $holdingName) -and $null -ne (Get-TestWebResource -Name $webResourceNames.W1);
    };

    # ============================================================
    # Start-XrmSolutionUpgrade
    # ============================================================
    Write-Section "Start-XrmSolutionUpgrade";

    $upgradeError = $null;
    $upgradeOutput = $null;
    try { $upgradeOutput = Start-XrmSolutionUpgrade -XrmClient $Global:XrmClient -SolutionUniqueName $solutionName -ErrorAction Stop; } catch { $upgradeError = $_.Exception.Message; }
    Assert-Test "DeleteAndPromote succeeded, nothing returned$(if ($upgradeError) { ": $upgradeError" })" { $null -eq $upgradeError -and $null -eq $upgradeOutput };
    Assert-Test "Base solution now 1.1 ($(Get-TestSolutionState -UniqueName $solutionName)), holding solution gone" {
        (Get-TestSolutionState -UniqueName $solutionName) -eq "1.1.0.0 managed=True" -and -not (Test-XrmSolution -XrmClient $Global:XrmClient -SolutionUniqueName $holdingName);
    };
    Assert-Test "W1 deleted by the upgrade, W2 kept" { $null -eq (Get-TestWebResource -Name $webResourceNames.W1) -and $null -ne (Get-TestWebResource -Name $webResourceNames.W2) };

    # ============================================================
    # Get-XrmSolutionHistory
    # ============================================================
    Write-Section "Get-XrmSolutionHistory";

    $history = @(Get-XrmSolutionHistory -XrmClient $Global:XrmClient);
    $testRows = @($history | Where-Object { $_.msdyn_name -in $solutionName, $holdingName });
    Write-Host "  Rows of the test solution: $(($testRows | ForEach-Object { "$($_.msdyn_name) $($_.msdyn_operation)/$($_.msdyn_suboperation) $($_.msdyn_solutionversion) $($_.msdyn_result)" }) -join ' | ')" -ForegroundColor Gray;
    Assert-Test "Rows of the test solution listed (import 1.0, holding import 1.1 and upgrade), all successful" {
        @($testRows | Where-Object { $_.msdyn_operation -eq "Import" -and $_.msdyn_solutionversion -eq "1.0.0.0" }).Count -ge 1 -and
        @($testRows | Where-Object { $_.msdyn_operation -eq "Import" -and $_.msdyn_solutionversion -eq "1.1.0.0" }).Count -ge 1 -and
        @($testRows | Where-Object { $_.msdyn_suboperation -eq "Upgrade" }).Count -ge 2 -and
        @($testRows | Where-Object { $_.msdyn_result -ne "Success" }).Count -eq 0;
    };
    $expectedProperties = "msdyn_starttime", "msdyn_operation", "msdyn_suboperation", "msdyn_name", "msdyn_solutionversion", "msdyn_publishername", "msdyn_status", "msdyn_result", "msdyn_endtime", "msdyn_solutionid";
    Assert-Test "Selected columns present" { $history.Count -gt 0 -and @($expectedProperties | Where-Object { $history[0].PSObject.Properties.Name -notcontains $_ }).Count -eq 0 };
    $endTimes = @($history | Select-Object -First 20 | ForEach-Object { $_.msdyn_endtime } | Where-Object { $_ } | ForEach-Object { [datetime]$_ });
    $sorted = $true;
    for ($i = 1; $i -lt $endTimes.Count; $i++) { if ($endTimes[$i] -gt $endTimes[$i - 1]) { $sorted = $false; } }
    Assert-Test "Latest first (msdyn_endtime descending)" { $endTimes.Count -gt 1 -and $sorted };
    $fewRows = @(Get-XrmSolutionHistory -XrmClient $Global:XrmClient -Take 5);
    Assert-Test "-Take 5 returns at most 5 rows (got $($fewRows.Count))" { $fewRows.Count -ge 1 -and $fewRows.Count -le 5 };

    # ============================================================
    # Clear-XrmSolutions
    # ============================================================
    Write-Section "Clear-XrmSolutions - outside an interactive session";

    $pwshPath = [System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName;
    $manifestPath = [System.IO.Path]::GetFullPath([System.IO.Path]::Combine($PSScriptRoot, "..", "..", "PowerDataOps.psd1"));
    $childScript = "Import-Module '$manifestPath' -DisableNameChecking -WarningAction SilentlyContinue | Out-Null; try { Clear-XrmSolutions -ErrorAction Stop; 'NO ERROR' } catch { 'ERROR: ' + `$_.Exception.Message }";
    $childOutput = (& $pwshPath -NoProfile -NonInteractive -Command $childScript 2>&1 | Out-String);
    Assert-Test "pwsh -NonInteractive: error naming the grid, no grid shown" { $childOutput -match "ERROR: .*Out-GridView" -and $childOutput -match "NonInteractive" };

    Write-Section "Clear-XrmSolutions - stand-in for the selection grid";

    $module = Get-Module PowerDataOps;
    $selectCommandBackup = & $module { (Get-Command Select-XrmSolutions -CommandType Function).ScriptBlock };
    $Global:PdoClearSolutionsTest = @{ Calls = [System.Collections.Generic.List[object]]::new(); Rows = @() };
    & $module {
        Set-Item -Path function:script:Select-XrmSolutions -Value {
            param($XrmClient, $OutputMode, $Columns)
            # PdoClearSolutionsStandIn
            $Global:PdoClearSolutionsTest.Calls.Add([PSCustomObject]@{ OutputMode = "$OutputMode"; Columns = @($Columns) });
            $Global:PdoClearSolutionsTest.Rows;
        };
    };
    $standInActive = (& $module { (Get-Command Select-XrmSolutions).ScriptBlock.ToString() }) -like "*PdoClearSolutionsStandIn*";
    Assert-Test "Stand-in active in the module scope" { $standInActive };

    if ($standInActive) {
        $solutionRow = Get-XrmSolution -XrmClient $Global:XrmClient -SolutionUniqueName $solutionName -Columns "uniquename", "friendlyname";
        $missingRow = [PSCustomObject]@{ uniquename = "pdo_missing_$suffix"; friendlyname = "PDO missing $suffix" };
        $Global:PdoClearSolutionsTest.Rows = @($missingRow, $solutionRow);

        $clearSolutionsWhatIfErrors = $null;
        Clear-XrmSolutions -XrmClient $Global:XrmClient -Columns "friendlyname" -WhatIf -ErrorVariable clearSolutionsWhatIfErrors *>&1 | Out-Null;
        $firstCall = $Global:PdoClearSolutionsTest.Calls | Select-Object -First 1;
        Assert-Test "Selection asked with OutputMode Multiple, uniquename added to the columns" {
            $null -ne $firstCall -and $firstCall.OutputMode -eq "Multiple" -and $firstCall.Columns -contains "uniquename" -and $firstCall.Columns -contains "friendlyname";
        };
        Assert-Test "-WhatIf: test solution kept" { (Get-TestSolutionState -UniqueName $solutionName) -eq "1.1.0.0 managed=True" };

        $clearSolutionsOutput = Clear-XrmSolutions -XrmClient $Global:XrmClient -TimeOutInMinutes 30 *>&1 | Out-String -Width 400;
        Assert-Test "A failing solution is reported and the next one processed: [KO] then [OK]" {
            $clearSolutionsOutput -match "\[KO :[^\]]*pdo_missing_$suffix" -and $clearSolutionsOutput -match "\[OK\]";
        };
        Assert-Test "Managed test solution uninstalled, W2 deleted with it" {
            -not (Test-XrmSolution -XrmClient $Global:XrmClient -SolutionUniqueName $solutionName) -and $null -eq (Get-TestWebResource -Name $webResourceNames.W2);
        };
    }
}
finally {
    Write-Section "Cleanup";
    if ($selectCommandBackup) {
        $restoreBlock = $selectCommandBackup;
        & (Get-Module PowerDataOps) { param($block) Set-Item -Path function:script:Select-XrmSolutions -Value $block; } $restoreBlock;
        Assert-Test "Select-XrmSolutions restored" { (& (Get-Module PowerDataOps) { (Get-Command Select-XrmSolutions).ScriptBlock.ToString() }) -notlike "*PdoClearSolutionsStandIn*" };
    }
    Remove-Variable -Name PdoClearSolutionsTest -Scope Global -ErrorAction SilentlyContinue;
    foreach ($name in $holdingName, $solutionName) {
        try { Uninstall-XrmSolution -XrmClient $Global:XrmClient -SolutionUniqueName $name -IfExists | Out-Null; } catch { Write-Host "  Cleanup of solution $($name): $($_.Exception.Message)" -ForegroundColor Yellow; }
    }
    foreach ($name in $webResourceNames.Values) {
        $leftover = Get-TestWebResource -Name $name;
        if ($leftover) { $Global:XrmClient | Remove-XrmRecord -LogicalName "webresource" -Id $leftover.Id; }
    }
    $publisher = $Global:XrmClient | Get-XrmRecord -LogicalName "publisher" -AttributeName "uniquename" -Value $publisherUniqueName -Columns "uniquename" -IfExists;
    if ($publisher) { $Global:XrmClient | Remove-XrmRecord -LogicalName "publisher" -Id $publisher.Id; }
    Remove-Item -Path $root -Recurse -Force -ErrorAction SilentlyContinue;
    Assert-Test "Test solutions, web resources and publisher removed" {
        -not (Test-XrmSolution -XrmClient $Global:XrmClient -SolutionUniqueName $solutionName) -and -not (Test-XrmSolution -XrmClient $Global:XrmClient -SolutionUniqueName $holdingName) -and
        $null -eq (Get-TestWebResource -Name $webResourceNames.W1) -and $null -eq (Get-TestWebResource -Name $webResourceNames.W2) -and
        -not (Test-XrmPublisher -XrmClient $Global:XrmClient -PublisherUniqueName $publisherUniqueName);
    };
}

Write-TestSummary;
