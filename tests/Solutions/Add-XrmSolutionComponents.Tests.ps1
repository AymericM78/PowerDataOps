<#
    Integration Test: Add-XrmSolutionComponents
    Tests batch add behavior for solution components.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$randomSuffix = Get-Random -Minimum 10000 -Maximum 99999;

Write-Section "Setup publisher and solution";

$publisherUniqueName = "pdotestbatch${randomSuffix}";
$publisherDisplayName = "PDO Batch Publisher $randomSuffix";
$publisherPrefix = "pdb";

$publisherRef = $Global:XrmClient | Add-XrmPublisher `
    -UniqueName $publisherUniqueName `
    -DisplayName $publisherDisplayName `
    -Prefix $publisherPrefix `
    -OptionValuePrefix (10000 + ($randomSuffix % 89999)) `
    -Description "Integration test publisher for Add-XrmSolutionComponents";

Assert-Test "Publisher created" {
    $publisherRef -ne $null -and $publisherRef.Id -ne [Guid]::Empty;
};

$solutionUniqueName = "pdotestbatchsol${randomSuffix}";
$solutionDisplayName = "PDO Batch Solution $randomSuffix";

$solutionRef = $Global:XrmClient | Add-XrmSolution `
    -UniqueName $solutionUniqueName `
    -DisplayName $solutionDisplayName `
    -PublisherReference $publisherRef `
    -Version "1.0.0.0" `
    -Description "Integration test solution for Add-XrmSolutionComponents";

Assert-Test "Solution created" {
    $solutionRef -ne $null -and $solutionRef.Id -ne [Guid]::Empty;
};

Write-Section "Batch add components";

$retrieveReq = New-Object Microsoft.Xrm.Sdk.Messages.RetrieveEntityRequest;
$retrieveReq.LogicalName = "account";
$retrieveReq.EntityFilters = [Microsoft.Xrm.Sdk.Metadata.EntityFilters]::Entity;
$retrieveResp = $Global:XrmClient.Execute($retrieveReq);
$accountMetadataId = $retrieveResp.EntityMetadata.MetadataId;

Assert-Test "Account metadata id retrieved" {
    $accountMetadataId -ne $null -and $accountMetadataId -ne [Guid]::Empty;
};

$components = @(
    [pscustomobject]@{ ComponentId = $accountMetadataId; ComponentType = 1 },
    [pscustomobject]@{ ComponentId = [Guid]::NewGuid(); ComponentType = 1 }
);

$results = @($Global:XrmClient | Add-XrmSolutionComponents `
    -SolutionUniqueName $solutionUniqueName `
    -Components $components `
    -ContinueOnError $true);

Assert-Test "Add-XrmSolutionComponents returns 2 result rows" {
    $results.Count -eq 2;
};

$successResult = $results | Where-Object { $_.ComponentId -eq $accountMetadataId } | Select-Object -First 1;
Assert-Test "Valid component added successfully" {
    $successResult -ne $null -and $successResult.Success -eq $true;
};

$failureResult = $results | Where-Object { $_.Success -eq $false } | Select-Object -First 1;
Assert-Test "Invalid component reported as failure" {
    $failureResult -ne $null -and -not [string]::IsNullOrWhiteSpace($failureResult.ErrorMessage);
};

$solutionComponents = @($Global:XrmClient | Get-XrmSolutionComponents -SolutionUniqueName $solutionUniqueName -ComponentTypes @(1));
$containsAccountEntity = $false;
foreach ($component in $solutionComponents) {
    try {
        if ([Guid]::Parse($component.objectid.ToString()) -eq $accountMetadataId) {
            $containsAccountEntity = $true;
            break;
        }
    }
    catch {
    }
}
Assert-Test "Solution now contains account entity component" {
    $containsAccountEntity;
};

Write-Section "Add-XrmSolutionComponent - DoNotIncludeSubcomponents default by type";

$webResourceQuery = New-XrmQueryExpression -LogicalName "webresource" -Columns "name" -TopCount 2;
$webResources = @($Global:XrmClient | Get-XrmMultipleRecords -Query $webResourceQuery);

$singleResponse = $Global:XrmClient | Add-XrmSolutionComponent -SolutionUniqueName $solutionUniqueName -ComponentId $webResources[0].Id -ComponentType 61;
Assert-Test "Web resource (type 61) added without DoNotIncludeSubcomponents" {
    $null -ne $singleResponse;
};

$batchResults = @($Global:XrmClient | Add-XrmSolutionComponents -SolutionUniqueName $solutionUniqueName -Components @(
        [pscustomobject]@{ ComponentId = $webResources[1].Id; ComponentType = 61 }
    ));
Assert-Test "Add-XrmSolutionComponents - web resource added with the default" {
    $batchResults.Count -eq 1 -and $batchResults[0].Success -eq $true;
};

$hashtableResults = @($Global:XrmClient | Add-XrmSolutionComponents -SolutionUniqueName $solutionUniqueName -Components @(
        @{ ComponentId = $webResources[0].Id; ComponentType = 61 },
        [ordered]@{ ComponentId = $webResources[1].Id; ComponentType = 61 }
    ));
Assert-Test "Descriptors given as hashtables are accepted (H16)" {
    $hashtableResults.Count -eq 2 -and @($hashtableResults | Where-Object { -not $_.Success }).Count -eq 0;
};

$addErrorMessage = $null;
try {
    $Global:XrmClient | Add-XrmSolutionComponent -SolutionUniqueName "pdomissing$randomSuffix" -ComponentId $webResources[0].Id -ComponentType 61 | Out-Null;
}
catch {
    $addErrorMessage = $_.Exception.Message;
}
Assert-Test "Refused addition raises an error naming the solution" {
    $addErrorMessage -like "*pdomissing$randomSuffix*";
};

Write-Section "Copy-XrmSolutionComponents keeps the table behavior (M22)";

# account is in the source without its subcomponents (default of a table); letter is added with them
$letterMetadataId = (Get-XrmEntityMetadata -XrmClient $Global:XrmClient -LogicalName "letter" -Filter Entity).MetadataId;
$Global:XrmClient | Add-XrmSolutionComponent -SolutionUniqueName $solutionUniqueName -ComponentId $letterMetadataId -ComponentType 1 -DoNotIncludeSubcomponents $false | Out-Null;
$copyTargetName = "pdocopytarget$randomSuffix";
$copyTargetRef = $Global:XrmClient | Add-XrmSolution -UniqueName $copyTargetName -DisplayName "PDO Copy target $randomSuffix" -PublisherReference $publisherRef -Version "1.0.0.0" -Description "Integration test solution";
function Get-RootBehaviorInSolution([Guid]$SolutionId, [Guid]$ObjectId) {
    $behaviorQuery = New-XrmQueryExpression -LogicalName "solutioncomponent" -Columns "rootcomponentbehavior" |
        Add-XrmQueryCondition -Field "solutionid" -Condition Equal -Values $SolutionId |
        Add-XrmQueryCondition -Field "objectid" -Condition Equal -Values $ObjectId;
    $behaviorRows = Get-XrmMultipleRecords -XrmClient $Global:XrmClient -Query $behaviorQuery -AsEntity -AsArray;
    if ($behaviorRows.Count -eq 0) { return $null; }
    return $behaviorRows[0] | Get-XrmRowValue -Name "rootcomponentbehavior" -Raw;
}
$copyOutput = @(Copy-XrmSolutionComponents -XrmClient $Global:XrmClient -SourceSolutionUniqueName $solutionUniqueName -TargetSolutionUniqueName $copyTargetName -ErrorVariable copyErrors);
Assert-Test "Copied without error, nothing returned ($($copyErrors.Count) error, $($copyOutput.Count) output)" { $copyErrors.Count -eq 0 -and $copyOutput.Count -eq 0 };
$sourceAccountBehavior = Get-RootBehaviorInSolution -SolutionId $solutionRef.Id -ObjectId $accountMetadataId;
$targetAccountBehavior = Get-RootBehaviorInSolution -SolutionId $copyTargetRef.Id -ObjectId $accountMetadataId;
$targetLetterBehavior = Get-RootBehaviorInSolution -SolutionId $copyTargetRef.Id -ObjectId $letterMetadataId;
Assert-Test "Table without subcomponents copied as such (source $sourceAccountBehavior, target $targetAccountBehavior)" { $null -ne $targetAccountBehavior -and $targetAccountBehavior -eq $sourceAccountBehavior };
Assert-Test "Table with all its subcomponents copied with them (target $targetLetterBehavior, was copied without)" { $targetLetterBehavior -eq 0 };
Assert-Test "Web resources copied too" { @($webResources | Where-Object { Test-XrmSolutionComponent -XrmClient $Global:XrmClient -SolutionUniqueName $copyTargetName -ComponentId $_.Id -ComponentType 61 }).Count -eq $webResources.Count };

Write-Section "Cleanup";

try { $Global:XrmClient | Remove-XrmRecord -LogicalName "solution" -Id $copyTargetRef.Id; } catch { Write-Host "  Cleanup of the copy target: $($_.Exception.Message)" -ForegroundColor Yellow; }
try { $Global:XrmClient | Remove-XrmSolutionComponent -SolutionUniqueName $solutionUniqueName -ComponentId $letterMetadataId -ComponentType 1; } catch { }

foreach ($webResource in $webResources) {
    try {
        $Global:XrmClient | Remove-XrmSolutionComponent -SolutionUniqueName $solutionUniqueName -ComponentId $webResource.Id -ComponentType 61;
    }
    catch {
    }
}

try {
    $Global:XrmClient | Remove-XrmSolutionComponent -SolutionUniqueName $solutionUniqueName -ComponentId $accountMetadataId -ComponentType 1;
}
catch {
}

try {
    $Global:XrmClient | Remove-XrmRecord -LogicalName "solution" -Id $solutionRef.Id;
}
catch {
}
Assert-Test "Solution cleanup executed" { $true };

try {
    $Global:XrmClient | Remove-XrmRecord -LogicalName "publisher" -Id $publisherRef.Id;
}
catch {
}
Assert-Test "Publisher cleanup executed" { $true };

Write-TestSummary;
