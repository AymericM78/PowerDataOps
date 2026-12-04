<#
    Integration Test: Upsert-XrmWebResource / Sync-XrmWebResources
    Default output (id only when created or updated), -PassThru object, skipped files, and folder synchronization with publish.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$randomSuffix = Get-Random -Minimum 10000 -Maximum 99999;
$prefix = "pdw";
$folder = Join-Path $env:TEMP "PdoWebResources_$randomSuffix";
$scriptFolder = Join-Path $folder "$($prefix)_\scripts";
New-Item -ItemType Directory -Path $scriptFolder -Force | Out-Null;

Write-Section "Setup publisher and solution";

$publisherRef = $Global:XrmClient | Add-XrmPublisher -UniqueName "pdowebres$randomSuffix" -DisplayName "PDO WebResources $randomSuffix" -Prefix $prefix -OptionValuePrefix (10000 + ($randomSuffix % 89999)) -Description "Integration test publisher";
$solutionUniqueName = "pdowebressol$randomSuffix";
$solutionRef = $Global:XrmClient | Add-XrmSolution -UniqueName $solutionUniqueName -DisplayName "PDO WebResources $randomSuffix" -PublisherReference $publisherRef -Version "1.0.0.0" -Description "Integration test solution";
Assert-Test "Publisher and solution created" { $null -ne $publisherRef -and $null -ne $solutionRef };

Write-Section "Upsert-XrmWebResource";

$scriptPath = Join-Path $scriptFolder "test$randomSuffix.js";
Set-Content -Path $scriptPath -Value "// version 1" -NoNewline;
$expectedName = "$($prefix)_/scripts/test$randomSuffix.js";

$createdOutput = @($Global:XrmClient | Upsert-XrmWebResource -FilePath $scriptPath -SolutionUniqueName $solutionUniqueName);
Assert-Test "Created: returns only the webresource id (no solution component response leaked)" {
    $createdOutput.Count -eq 1 -and $createdOutput[0] -is [Guid];
};
$webResourceId = $createdOutput[0];

$unchangedOutput = @($Global:XrmClient | Upsert-XrmWebResource -FilePath $scriptPath -SolutionUniqueName $solutionUniqueName);
Assert-Test "Unchanged: returns nothing by default" {
    $unchangedOutput.Count -eq 0;
};

$unchangedResult = $Global:XrmClient | Upsert-XrmWebResource -FilePath $scriptPath -SolutionUniqueName $solutionUniqueName -PassThru;
Assert-Test "Unchanged with -PassThru: Id, Name, Changed = false" {
    $unchangedResult.Id -eq $webResourceId -and $unchangedResult.Name -eq $expectedName -and $unchangedResult.Changed -eq $false -and $unchangedResult.Skipped -eq $false;
};

Set-Content -Path $scriptPath -Value "// version 2" -NoNewline;
$updatedResult = $Global:XrmClient | Upsert-XrmWebResource -FilePath $scriptPath -SolutionUniqueName $solutionUniqueName -PassThru;
Assert-Test "Updated with -PassThru: Changed = true" {
    $updatedResult.Id -eq $webResourceId -and $updatedResult.Changed -eq $true;
};

# "var a" and "vaX a" differ by the case of one base64 character only (dmFyIGE= / dmFYIGE=)
Set-Content -Path $scriptPath -Value "var a" -NoNewline;
$Global:XrmClient | Upsert-XrmWebResource -FilePath $scriptPath -SolutionUniqueName $solutionUniqueName | Out-Null;
# The content is compared with the published one
Publish-XrmComponent -XrmClient $Global:XrmClient -ComponentName "webresource" -ComponentId "$webResourceId" | Out-Null;
Set-Content -Path $scriptPath -Value "vaX a" -NoNewline;
$caseResult = $Global:XrmClient | Upsert-XrmWebResource -FilePath $scriptPath -SolutionUniqueName $solutionUniqueName -PassThru;
$caseRecord = Get-XrmMultipleComponents -XrmClient $Global:XrmClient -Query (New-XrmQueryExpression -LogicalName "webresource" -Columns "content" | Add-XrmQueryCondition -Field "name" -Condition Equal -Values $expectedName) -Unpublished;
Assert-Test "Base64 differing by case only: updated (H17)" {
    $caseResult.Changed -eq $true -and $caseRecord.content -ceq (Get-XrmBase64 -FilePath $scriptPath);
};

# Published content: "var a". Draft: "vaX a"
$draftQuery = New-XrmQueryExpression -LogicalName "webresource" -Columns "content" | Add-XrmQueryCondition -Field "name" -Condition Equal -Values $expectedName;
$draftResult = $Global:XrmClient | Upsert-XrmWebResource -FilePath $scriptPath -SolutionUniqueName $solutionUniqueName -PassThru;
Assert-Test "File equal to the draft, not published yet: Changed = true, so that it gets published" { $draftResult.Changed -eq $true };
Set-Content -Path $scriptPath -Value "var a" -NoNewline;
$revertResult = $Global:XrmClient | Upsert-XrmWebResource -FilePath $scriptPath -SolutionUniqueName $solutionUniqueName -PassThru;
$revertRecord = Get-XrmMultipleComponents -XrmClient $Global:XrmClient -Query $draftQuery -Unpublished;
Assert-Test "File equal to the published content, other draft: the draft is updated (M37)" {
    $revertResult.Changed -eq $true -and $revertRecord.content -ceq (Get-XrmBase64 -FilePath $scriptPath);
};
$sameResult = $Global:XrmClient | Upsert-XrmWebResource -FilePath $scriptPath -SolutionUniqueName $solutionUniqueName -PassThru;
Assert-Test "File equal to the published content and to the draft: Changed = false" { $sameResult.Changed -eq $false };

$otherPath = Join-Path $folder "other$randomSuffix.js";
Set-Content -Path $otherPath -Value "// no prefix" -NoNewline;
$skippedResult = $Global:XrmClient | Upsert-XrmWebResource -FilePath $otherPath -SolutionUniqueName $solutionUniqueName -PassThru;
Assert-Test "File without the prefix: Skipped with -PassThru" {
    $null -ne $skippedResult -and $skippedResult.Skipped -eq $true -and $null -eq $skippedResult.Id;
};

Write-Section "Upsert-XrmWebResource: name from a folder named as the prefix (H18)";
# Export-XrmWebResource writes pdw_/scripts/pdw_app.js as pdw_\scripts\pdw_app.js: the name must keep the folders
$prefixedPath = Join-Path $scriptFolder "$($prefix)_named$randomSuffix.js";
Set-Content -Path $prefixedPath -Value "// prefixed file name" -NoNewline;
$prefixedResult = $Global:XrmClient | Upsert-XrmWebResource -FilePath $prefixedPath -SolutionUniqueName $solutionUniqueName -PassThru;
Assert-Test "File name starting with the prefix, under the prefix folder: $($prefixedResult.Name)" { $prefixedResult.Name -eq "$($prefix)_/scripts/$($prefix)_named$randomSuffix.js" -and $prefixedResult.Changed };
$namedResult = $Global:XrmClient | Upsert-XrmWebResource -FilePath $otherPath -SolutionUniqueName $solutionUniqueName -Name "$($prefix)_/explicit/named$randomSuffix.js" -PassThru;
Assert-Test "-Name overrides the name taken from the path: $($namedResult.Name)" { $namedResult.Name -eq "$($prefix)_/explicit/named$randomSuffix.js" -and $namedResult.Changed };

# A webresource created before 2.0.0.80 from this layout was named after the file alone: it is updated, not duplicated
$legacyFileName = "$($prefix)_legacy$randomSuffix.js";
$legacyPath = Join-Path $scriptFolder $legacyFileName;
Set-Content -Path $legacyPath -Value "// legacy v1" -NoNewline;
$legacyCreated = $Global:XrmClient | Upsert-XrmWebResource -FilePath $legacyPath -SolutionUniqueName $solutionUniqueName -Name $legacyFileName -PassThru;
Set-Content -Path $legacyPath -Value "// legacy v2" -NoNewline;
$legacyUpdated = $Global:XrmClient | Upsert-XrmWebResource -FilePath $legacyPath -SolutionUniqueName $solutionUniqueName -PassThru;
$legacyDuplicate = $Global:XrmClient | Get-XrmRecord -LogicalName "webresource" -AttributeName "name" -Value "$($prefix)_/scripts/$legacyFileName" -Columns "name";
Assert-Test "Existing webresource named after the file alone: updated, not duplicated ($($legacyUpdated.Name))" {
    $legacyUpdated.Id -eq $legacyCreated.Id -and $legacyUpdated.Name -eq $legacyFileName -and $legacyUpdated.Changed -and $null -eq $legacyDuplicate;
};

Write-Section "Sync-XrmWebResources";

$secondPath = Join-Path $scriptFolder "second$randomSuffix.js";
Set-Content -Path $secondPath -Value "// second" -NoNewline;
$syncError = $null;
try {
    $Global:XrmClient | Sync-XrmWebResources -FolderPath $folder -SolutionUniqueName $solutionUniqueName -SynchronizationMode Full | Out-Null;
}
catch {
    $syncError = $_.Exception.Message;
}
Assert-Test "Folder synchronized and published without error" { $null -eq $syncError };

$secondRecord = $Global:XrmClient | Get-XrmRecord -LogicalName "webresource" -AttributeName "name" -Value "$($prefix)_/scripts/second$randomSuffix.js" -Columns "name";
Assert-Test "New file created by the synchronization" { $null -ne $secondRecord };

Write-Section "Sync-XrmWebResources: a failing file (M24)";
# A space is refused in a webresource name: this file fails, the next one is still created and published
$badPath = Join-Path $scriptFolder "bad name$randomSuffix.js";
Set-Content -Path $badPath -Value "// bad name" -NoNewline;
$thirdPath = Join-Path $scriptFolder "third$randomSuffix.js";
Set-Content -Path $thirdPath -Value "// third" -NoNewline;
$Global:XrmClient | Sync-XrmWebResources -FolderPath $folder -SolutionUniqueName $solutionUniqueName -SynchronizationMode Full -ErrorVariable syncErrors -ErrorAction SilentlyContinue | Out-Null;
$failedFiles = @($syncErrors | Where-Object { $_.TargetObject } | ForEach-Object { $_.TargetObject });
Assert-Test "One error at the end, naming the failed file ($($syncErrors.Count) error, $($failedFiles.Count) file)" { $failedFiles.Count -eq 1 -and (Get-Item -LiteralPath $failedFiles[0].FilePath).FullName -eq (Get-Item -LiteralPath $badPath).FullName };
$thirdRecord = $Global:XrmClient | Get-XrmRecord -LogicalName "webresource" -AttributeName "name" -Value "$($prefix)_/scripts/third$randomSuffix.js" -Columns "content";
Assert-Test "The file after the failing one is created and published" { $null -ne $thirdRecord -and $thirdRecord.content -ceq (Get-XrmBase64 -FilePath $thirdPath) };

Write-Section "Cleanup";

$extraRecords = @("$($prefix)_/scripts/$($prefix)_named$randomSuffix.js", "$($prefix)_/explicit/named$randomSuffix.js", "$($prefix)_legacy$randomSuffix.js") | ForEach-Object { $Global:XrmClient | Get-XrmRecord -LogicalName "webresource" -AttributeName "name" -Value $_ -Columns "name" };
foreach ($id in @($webResourceId, $secondRecord.Id, $thirdRecord.Id) + @($extraRecords | ForEach-Object { $_.Id })) {
    if ($id) {
        try { $Global:XrmClient | Remove-XrmRecord -LogicalName "webresource" -Id $id; } catch { }
    }
}
try { $Global:XrmClient | Remove-XrmRecord -LogicalName "solution" -Id $solutionRef.Id; } catch { }
try { $Global:XrmClient | Remove-XrmRecord -LogicalName "publisher" -Id $publisherRef.Id; } catch { }
Remove-Item -Path $folder -Recurse -Force -ErrorAction SilentlyContinue;
Assert-Test "Cleanup complete" { $true };

Write-TestSummary;
