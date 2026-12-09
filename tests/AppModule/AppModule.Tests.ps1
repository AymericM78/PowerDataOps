<#
    Integration Test: model-driven app lifecycle
    Add-XrmAppModule (-Name, -Description, -WebResourceId: the platform refuses an app without an icon), Get-XrmAppModules
    (-Name, -UniqueName, -Id, -Unpublished), Set-XrmAppModule (-Name, -Description), Test-XrmAppModule (ValidateApp), Remove-XrmAppModule.
    The app is never published: it is read with -Unpublished, then removed.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$suffix = Get-Random -Minimum 10000 -Maximum 99999;
$name = "PDO AppModule $suffix";
$uniqueName = "pdoappmodule$suffix";
$columns = "name", "uniquename", "description", "webresourceid";
$appRef = $null;

$iconQuery = New-XrmQueryExpression -LogicalName "webresource" -Columns "name" -TopCount 1 | Add-XrmQueryCondition -Field "webresourcetype" -Condition Equal -Values 11;
$icon = (Get-XrmMultipleRecords -XrmClient $Global:XrmClient -Query $iconQuery -AsArray)[0];
$defaultSolution = Get-XrmSolution -XrmClient $Global:XrmClient -SolutionUniqueName "Default" -Columns "publisherid";

try {
    # ============================================================
    # Add-XrmAppModule
    # ============================================================
    Write-Section "Add-XrmAppModule";

    Assert-Test "SVG web resource found for the icon ($($icon.name))" { $null -ne $icon };
    $appRef = Add-XrmAppModule -XrmClient $Global:XrmClient -Name $name -UniqueName $uniqueName -Description "Created by AppModule.Tests.ps1" -WebResourceId $icon.Id -PublisherReference $defaultSolution.publisherid_Value;
    Assert-Test "EntityReference of the new app returned" { $appRef -is [Microsoft.Xrm.Sdk.EntityReference] -and $appRef.LogicalName -eq "appmodule" -and $appRef.Id -ne [Guid]::Empty };

    $noIconError = $null;
    try { Add-XrmAppModule -XrmClient $Global:XrmClient -Name "$name no icon" -UniqueName "pdoappnoicon$suffix" -ErrorAction Stop | Out-Null; } catch { $noIconError = $_.Exception.Message; }
    Assert-Test "Without -WebResourceId: refused by the platform ($noIconError)" { $null -ne $noIconError };

    # ============================================================
    # Get-XrmAppModules
    # ============================================================
    Write-Section "Get-XrmAppModules";

    $byName = @(Get-XrmAppModules -XrmClient $Global:XrmClient -Name $name -Unpublished -Columns $columns);
    Assert-Test "-Name -Unpublished: the new app ($($byName.Count) row)" { $byName.Count -eq 1 -and $byName[0].Id -eq $appRef.Id };
    $app = $byName[0];
    $appIcon = if ($app) { $app | Get-XrmAttributeValue -Name "webresourceid" } else { $null };
    Assert-Test "Unique name, description and icon persisted" {
        $app.uniquename -eq $uniqueName -and $app.description -eq "Created by AppModule.Tests.ps1" -and $appIcon -eq $icon.Id;
    };

    Assert-Test "-UniqueName -Unpublished: found" { @(Get-XrmAppModules -XrmClient $Global:XrmClient -UniqueName $uniqueName -Unpublished -Columns "name" | Where-Object { $_.Id -eq $appRef.Id }).Count -eq 1 };
    Assert-Test "-Id -Unpublished: found" { @(Get-XrmAppModules -XrmClient $Global:XrmClient -Id $appRef.Id -Unpublished -Columns "name").Count -eq 1 };
    Assert-Test "Without -Unpublished: not listed before publishing" { @(Get-XrmAppModules -XrmClient $Global:XrmClient -Id $appRef.Id -Columns "name").Count -eq 0 };

    # ============================================================
    # Set-XrmAppModule
    # ============================================================
    Write-Section "Set-XrmAppModule";

    $setOutput = @(Set-XrmAppModule -XrmClient $Global:XrmClient -AppModuleReference $appRef -Name "$name renamed" -Description "Updated description");
    $updated = @(Get-XrmAppModules -XrmClient $Global:XrmClient -Id $appRef.Id -Unpublished -Columns $columns)[0];
    Assert-Test "Name and description updated, unique name kept, nothing returned" {
        $setOutput.Count -eq 0 -and $updated.name -eq "$name renamed" -and $updated.description -eq "Updated description" -and $updated.uniquename -eq $uniqueName;
    };

    # ============================================================
    # Test-XrmAppModule
    # ============================================================
    Write-Section "Test-XrmAppModule";

    # An app without a site map is not valid
    $validation = Test-XrmAppModule -XrmClient $Global:XrmClient -AppModuleId $appRef.Id;
    $issues = @($validation.ValidationIssueList);
    $issueText = ($issues | ForEach-Object { "$($_.ErrorType): $($_.Message)" }) -join " | ";
    Assert-Test "Validation result returned, app without site map not valid ($issueText)" {
        $null -ne $validation -and $validation.ValidationSuccess -eq $false -and $issues.Count -ge 1;
    };

    # ============================================================
    # Remove-XrmAppModule
    # ============================================================
    Write-Section "Remove-XrmAppModule";

    $removeError = $null;
    try { Remove-XrmAppModule -XrmClient $Global:XrmClient -AppModuleReference $appRef -ErrorAction Stop | Out-Null; } catch { $removeError = $_.Exception.Message; }
    $gone = @(Get-XrmAppModules -XrmClient $Global:XrmClient -Id $appRef.Id -Unpublished -Columns "name");
    Assert-Test "App removed $removeError" { $null -eq $removeError -and $gone.Count -eq 0 };
    if ($gone.Count -eq 0) { $appRef = $null; }
}
finally {
    # ============================================================
    # Cleanup (after a failure above)
    # ============================================================
    if ($appRef) {
        Write-Section "Cleanup";
        try { $Global:XrmClient | Remove-XrmAppModule -AppModuleReference $appRef; } catch { Write-Host "  Cleanup failed: $($_.Exception.Message)" -ForegroundColor Red; }
        Assert-Test "Test app removed" { @(Get-XrmAppModules -XrmClient $Global:XrmClient -Id $appRef.Id -Unpublished -Columns "name").Count -eq 0 };
    }
    $leftovers = @(Get-XrmAppModules -XrmClient $Global:XrmClient -UniqueName "pdoappnoicon$suffix" -Unpublished -Columns "name");
    foreach ($leftover in $leftovers) { $Global:XrmClient | Remove-XrmAppModule -AppModuleReference $leftover.Reference; }
}

Write-TestSummary;
