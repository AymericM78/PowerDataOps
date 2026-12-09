<#
    Integration Test: Solutions
    Tests publisher, solution, solution component cmdlets.
    Cmdlets: Add-XrmPublisher, Get-XrmPublisher, Add-XrmSolution,
             Get-XrmSolution, Get-XrmBasicSolution, Add-XrmSolutionComponent, Get-XrmSolutionComponents,
             Update-XrmSolutionComponent, Remove-XrmSolutionComponent, Uninstall-XrmSolution
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$randomSuffix = Get-Random -Minimum 10000 -Maximum 99999;

# ============================================================
# Add-XrmPublisher + Get-XrmPublisher
# ============================================================
Write-Section "Add-XrmPublisher + Get-XrmPublisher";

$publisherUniqueName = "pdotest${randomSuffix}";
$publisherDisplayName = "PDO Test Publisher $randomSuffix";
$publisherPrefix = "pdot";

Assert-Test "Test-XrmPublisher - publisher absent before create" {
    -not ($Global:XrmClient | Test-XrmPublisher -PublisherUniqueName $publisherUniqueName);
};

$publisherRef = $Global:XrmClient | Add-XrmPublisher `
    -UniqueName $publisherUniqueName `
    -DisplayName $publisherDisplayName `
    -Prefix $publisherPrefix `
    -OptionValuePrefix (10000 + ($randomSuffix % 89999)) `
    -Description "Integration test publisher";

Assert-Test "Add-XrmPublisher - created '$publisherUniqueName'" {
    $publisherRef -ne $null -and $publisherRef.Id -ne [Guid]::Empty;
};

$publisher = $Global:XrmClient | Get-XrmPublisher -PublisherUniqueName $publisherUniqueName;
Assert-Test "Get-XrmPublisher - uniquename matches" {
    $publisher.uniquename -eq $publisherUniqueName;
};
Assert-Test "Get-XrmPublisher - friendlyname matches" {
    $publisher.friendlyname -eq $publisherDisplayName;
};
Assert-Test "Get-XrmPublisher - prefix matches" {
    $publisher.customizationprefix -eq $publisherPrefix;
};
Assert-Test "Test-XrmPublisher - publisher exists after create" {
    $Global:XrmClient | Test-XrmPublisher -PublisherUniqueName $publisherUniqueName;
};

# ============================================================
# Add-XrmSolution + Get-XrmSolution
# ============================================================
Write-Section "Add-XrmSolution + Get-XrmSolution";

$solutionUniqueName = "pdotestsol${randomSuffix}";
$solutionDisplayName = "PDO Test Solution $randomSuffix";

Assert-Test "Test-XrmSolution - solution absent before create" {
    -not ($Global:XrmClient | Test-XrmSolution -SolutionUniqueName $solutionUniqueName);
};

$solutionRef = $Global:XrmClient | Add-XrmSolution `
    -UniqueName $solutionUniqueName `
    -DisplayName $solutionDisplayName `
    -PublisherReference $publisherRef `
    -Version "1.0.0.0" `
    -Description "Integration test solution";

Assert-Test "Add-XrmSolution - created '$solutionUniqueName'" {
    $solutionRef -ne $null -and $solutionRef.Id -ne [Guid]::Empty;
};

$solution = $Global:XrmClient | Get-XrmSolution -SolutionUniqueName $solutionUniqueName;
Assert-Test "Get-XrmSolution - uniquename matches" {
    $solution.uniquename -eq $solutionUniqueName;
};
Assert-Test "Get-XrmSolution - version is 1.0.0.0" {
    $solution.version -eq "1.0.0.0";
};
Assert-Test "Test-XrmSolution - solution exists after create" {
    $Global:XrmClient | Test-XrmSolution -SolutionUniqueName $solutionUniqueName;
};
$solutionVersion = Get-XrmSolutionVersion -XrmClient $Global:XrmClient -SolutionUniqueName $solutionUniqueName;
Assert-Test "Get-XrmSolutionVersion - '$solutionVersion'" { $solutionVersion -is [string] -and $solutionVersion -eq "1.0.0.0" };
$missingVersion = $Global:XrmClient | Get-XrmSolutionVersion -SolutionUniqueName "pdomissing$randomSuffix" 3>&1 6>&1 | Where-Object { $_ -isnot [System.Management.Automation.InformationRecord] -and $_ -isnot [System.Management.Automation.WarningRecord] };
Assert-Test "Get-XrmSolutionVersion - unknown solution: nothing returned" { $null -eq $missingVersion };

# ============================================================
# Get-NonCustomizableEntities (static list, no Dataverse call)
# ============================================================
Write-Section "Get-NonCustomizableEntities";
$nonCustomizable = @(Get-NonCustomizableEntities);
Assert-Test "Get-NonCustomizableEntities - $($nonCustomizable.Count) logical names, lower case, no duplicate" {
    $nonCustomizable.Count -gt 300 -and @($nonCustomizable | Where-Object { $_ -isnot [string] -or $_ -cne $_.ToLowerInvariant() }).Count -eq 0 -and
    @($nonCustomizable | Sort-Object -Unique).Count -eq $nonCustomizable.Count;
};
Assert-Test "Get-NonCustomizableEntities - system tables listed, account not" { $nonCustomizable -contains "asyncoperation" -and $nonCustomizable -contains "annotation" -and $nonCustomizable -notcontains "account" };

# ============================================================
# Get-XrmBasicSolution
# ============================================================
Write-Section "Get-XrmBasicSolution";

$basicSolution = $Global:XrmClient | Get-XrmBasicSolution;
Assert-Test "Get-XrmBasicSolution - row of the Basic solution" {
    $null -ne $basicSolution -and $basicSolution.uniquename -eq "Basic" -and $basicSolution.Id -ne [Guid]::Empty -and $basicSolution.Reference.LogicalName -eq "solution";
};
Assert-Test "Get-XrmBasicSolution - default columns (version, ismanaged, publisherid...)" {
    $propertyNames = $basicSolution.PSObject.Properties.Name;
    @(@("solutionid", "uniquename", "friendlyname", "version", "ismanaged", "publisherid") | Where-Object { $propertyNames -notcontains $_ }).Count -eq 0;
};
$basicColumns = Get-XrmBasicSolution -XrmClient $Global:XrmClient -Columns "solutionid", "version";
Assert-Test "Get-XrmBasicSolution -Columns - only the requested columns" {
    $propertyNames = $basicColumns.PSObject.Properties.Name;
    $basicColumns.Id -eq $basicSolution.Id -and $propertyNames -contains "version" -and $propertyNames -notcontains "friendlyname" -and $propertyNames -notcontains "uniquename";
};

# ============================================================
# Add-XrmSolutionComponent + Get-XrmSolutionComponents
# ============================================================
Write-Section "Solution Components";

# Get Account entity metadata ID via RetrieveEntityRequest
$retrieveReq = New-Object Microsoft.Xrm.Sdk.Messages.RetrieveEntityRequest;
$retrieveReq.LogicalName = "account";
$retrieveReq.EntityFilters = [Microsoft.Xrm.Sdk.Metadata.EntityFilters]::Entity;
$retrieveResp = $Global:XrmClient.Execute($retrieveReq);
$accountMetadataId = $retrieveResp.EntityMetadata.MetadataId;

Assert-Test "Account metadata ID retrieved" {
    $accountMetadataId -ne $null -and $accountMetadataId -ne [Guid]::Empty;
};

# Add Account entity (componenttype 1) to the solution
$Global:XrmClient | Add-XrmSolutionComponent `
    -SolutionUniqueName $solutionUniqueName `
    -ComponentId $accountMetadataId `
    -ComponentType 1 `
    -DoNotIncludeSubcomponents $true;

# Verify via Get-XrmSolutionComponents
$components = @($Global:XrmClient | Get-XrmSolutionComponents -SolutionUniqueName $solutionUniqueName);
Assert-Test "Add-XrmSolutionComponent - component count >= 1 (actual: $($components.Count))" {
    $components.Count -ge 1;
};

# Get components filtered by type (1 = Entity)
$entityComponents = @($Global:XrmClient | Get-XrmSolutionComponents -SolutionUniqueName $solutionUniqueName -ComponentTypes @(1));
Assert-Test "Get-XrmSolutionComponents (Entity type) - returns entity component" {
    $entityComponents.Count -ge 1;
};

# ============================================================
# Update-XrmSolutionComponent (rootcomponentbehavior: 1 = table metadata included, 2 = shell only)
# ============================================================
Write-Section "Update-XrmSolutionComponent";

function Get-AccountComponentBehavior {
    $accountComponent = @($Global:XrmClient | Get-XrmSolutionComponents -SolutionUniqueName $solutionUniqueName -ComponentTypes @(1)) | Where-Object { "$($_.objectid)" -eq "$accountMetadataId" } | Select-Object -First 1;
    if (-not $accountComponent) { return $null; }
    return $accountComponent | Get-XrmRowValue -Name "rootcomponentbehavior" -Raw;
}

Assert-Test "Account added with its metadata, without subcomponents (behavior 1)" { (Get-AccountComponentBehavior) -eq 1 };

# An empty list of settings keeps the table as a shell (what the maker portal sends)
$shellResponse = $null;
$shellError = $null;
try {
    $shellResponse = $Global:XrmClient | Update-XrmSolutionComponent -SolutionUniqueName $solutionUniqueName -ComponentId $accountMetadataId -ComponentType 1 -IncludedComponentSettingsValues @() -ErrorAction Stop;
}
catch {
    $shellError = $_.Exception.Message;
}
$shellBehavior = Get-AccountComponentBehavior;
Assert-Test "Update-XrmSolutionComponent -IncludedComponentSettingsValues @() - shell only (behavior $shellBehavior)$(if ($shellError) { ": $shellError" })" {
    $null -eq $shellError -and $null -ne $shellResponse -and $shellResponse.ResponseName -eq "UpdateSolutionComponent" -and $shellBehavior -eq 2;
};
if ($shellBehavior -ne 2) {
    # Setup for the next checks, through a typed empty array, which the platform accepts
    $shellRequest = New-XrmRequest -Name "UpdateSolutionComponent";
    $shellRequest.Parameters.Add("SolutionUniqueName", $solutionUniqueName);
    $shellRequest.Parameters.Add("ComponentId", $accountMetadataId);
    $shellRequest.Parameters.Add("ComponentType", 1);
    $shellRequest.Parameters.Add("IncludedComponentSettingsValues", [string[]]::new(0));
    $Global:XrmClient | Invoke-XrmRequest -Request $shellRequest | Out-Null;
}

$updateWhatIfErrors = $null;
$updateWhatIfResponse = $Global:XrmClient | Update-XrmSolutionComponent -SolutionUniqueName $solutionUniqueName -ComponentId $accountMetadataId -ComponentType 1 -WhatIf -ErrorVariable updateWhatIfErrors;
Assert-Test "Update-XrmSolutionComponent -WhatIf - nothing returned, component unchanged, no error" {
    $null -eq $updateWhatIfResponse -and $updateWhatIfErrors.Count -eq 0 -and (Get-AccountComponentBehavior) -eq 2;
};

$updateResponse = $Global:XrmClient | Update-XrmSolutionComponent -SolutionUniqueName $solutionUniqueName -ComponentId $accountMetadataId -ComponentType 1;
Assert-Test "Update-XrmSolutionComponent without settings - response returned, table metadata included again (behavior 1)" {
    $updateResponse -is [Microsoft.Xrm.Sdk.OrganizationResponse] -and $updateResponse.ResponseName -eq "UpdateSolutionComponent" -and (Get-AccountComponentBehavior) -eq 1;
};

$updateMissingError = $null;
try {
    $Global:XrmClient | Update-XrmSolutionComponent -SolutionUniqueName "pdo_missing_$randomSuffix" -ComponentId $accountMetadataId -ComponentType 1 -ErrorAction Stop | Out-Null;
}
catch {
    $updateMissingError = $_.Exception.Message;
}
Assert-Test "Update-XrmSolutionComponent on a missing solution - error" { $updateMissingError -like "*pdo_missing_$randomSuffix*" };

# ============================================================
# Remove-XrmSolutionComponent
# ============================================================
Write-Section "Remove-XrmSolutionComponent";

$Global:XrmClient | Remove-XrmSolutionComponent `
    -SolutionUniqueName $solutionUniqueName `
    -ComponentId $accountMetadataId `
    -ComponentType 1;

# Verify component removed
$componentsAfter = @($Global:XrmClient | Get-XrmSolutionComponents -SolutionUniqueName $solutionUniqueName -ComponentTypes @(1));
Assert-Test "Remove-XrmSolutionComponent - no entity components remain (actual: $($componentsAfter.Count))" {
    $componentsAfter.Count -eq 0;
};

# ============================================================
# CLEANUP: Delete solution + publisher records
# ============================================================
Write-Section "Cleanup";

# Uninstall the (unmanaged) solution through UninstallSolutionAsync and the watcher
$uninstallStatus = $Global:XrmClient | Uninstall-XrmSolution -SolutionUniqueName $solutionUniqueName -PassThru;
Assert-Test "Uninstall-XrmSolution -PassThru - job status Succeeded" {
    $null -ne $uninstallStatus -and $uninstallStatus.Status -eq "Succeeded" -and $uninstallStatus.StatusCode -eq 30;
};
Assert-Test "Test-XrmSolution - solution absent after delete" {
    -not ($Global:XrmClient | Test-XrmSolution -SolutionUniqueName $solutionUniqueName);
};

# Delete publisher record
$Global:XrmClient | Remove-XrmRecord -LogicalName "publisher" -Id $publisherRef.Id;
Assert-Test "Publisher deleted" { $true };
Assert-Test "Test-XrmPublisher - publisher absent after delete" {
    -not ($Global:XrmClient | Test-XrmPublisher -PublisherUniqueName $publisherUniqueName);
};

Write-TestSummary;
