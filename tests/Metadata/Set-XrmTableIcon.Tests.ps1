<#
    Integration Test: Set-XrmTableIcon cmdlet
    Validates assigning an SVG webresource as the vector icon of a temporary table.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$prefix = 'new';
$tableName = "${prefix}_pdotableicon$(Get-Random -Minimum 10000 -Maximum 99999)";
$tableDisplayName = 'PDO Table Icon Test';
$tableCreated = $false;
$webResource = $null;
$svgFilePath = Join-Path $env:TEMP "$(Get-TestName -Prefix 'TableIcon').svg";
$webResourceName = "new_$(Get-TestName -Prefix 'TableIconResource').svg";

Write-Section 'Create Table';

$createTableResponse = $Global:XrmClient | Add-XrmTable `
    -LogicalName $tableName `
    -DisplayName $tableDisplayName `
    -PluralName "${tableDisplayName}s" `
    -Description 'Integration test table icon' `
    -OwnershipType ([Microsoft.Xrm.Sdk.Metadata.OwnershipTypes]::UserOwned) `
    -PrimaryAttributeSchemaName "${prefix}_name" `
    -PrimaryAttributeDisplayName 'Name' `
    -PrimaryAttributeMaxLength 200;

Assert-Test "Add-XrmTable - created '$tableName'" {
    $createTableResponse -ne $null;
};
$tableCreated = $true;

Write-Section 'Create SVG Webresource';

$svgContent = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16"><rect width="16" height="16" rx="3" fill="#0F6CBD"/></svg>';
[System.IO.File]::WriteAllText($svgFilePath, $svgContent, [System.Text.UTF8Encoding]::new($false));

$webResource = New-XrmEntity -LogicalName 'webresource' -Attributes @{
    'name' = $webResourceName;
    'displayname' = $webResourceName;
    'content' = (Get-XrmBase64 -FilePath $svgFilePath);
    'webresourcetype' = (New-XrmOptionSetValue -Value 11);
};
$webResource.Id = $Global:XrmClient | Add-XrmRecord -Record $webResource;

Assert-Test 'SVG webresource created' {
    $webResource.Id -ne [Guid]::Empty;
};

Write-Section 'Assign Table Icon';

$updatedMetadata = Set-XrmTableIcon -XrmClient $Global:XrmClient -EntityLogicalName $tableName -WebResourceName $webResourceName -PublishChanges $false;
Assert-Test 'Set-XrmTableIcon returns updated metadata' {
    $updatedMetadata -ne $null -and $updatedMetadata.LogicalName -eq $tableName -and $updatedMetadata.IconVectorName -eq $webResourceName;
};

$refreshedMetadata = $Global:XrmClient | Get-XrmEntityMetadata -LogicalName $tableName -Filter ([Microsoft.Xrm.Sdk.Metadata.EntityFilters]::Entity);
Assert-Test 'Table IconVectorName updated' {
    $refreshedMetadata.IconVectorName -eq $webResourceName;
};

Write-Section 'Publish the table only';

# The table metadata is read with its unpublished changes: a form of the table tells whether PublishXml did something
# (<entitys> instead of <entities> was accepted without error and published nothing)
$formQuery = New-XrmQueryExpression -LogicalName 'systemform' -Columns 'name' | Add-XrmQueryCondition -Field 'objecttypecode' -Condition Equal -Values $tableName;
$form = (Get-XrmMultipleRecords -XrmClient $Global:XrmClient -Query $formQuery -AsArray)[0];
$newFormName = "PDO form $(Get-Random)";
$Global:XrmClient | Update-XrmRecord -Record (New-XrmEntity -LogicalName 'systemform' -Id $form.Id -Attributes @{ name = $newFormName }) | Out-Null;
$nameBefore = (Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName 'systemform' -Id $form.Id -Columns 'name').name;
Publish-XrmComponent -XrmClient $Global:XrmClient -ComponentName 'entity' -ComponentId $tableName | Out-Null;
$nameAfter = (Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName 'systemform' -Id $form.Id -Columns 'name').name;
Assert-Test "Publish-XrmComponent entity publishes the form change (H6)" {
    $nameBefore -eq $form.name -and $nameAfter -eq $newFormName;
};

Write-Section 'Table not customizable';

$systemTable = 'privilege';
$systemMetadata = $Global:XrmClient | Get-XrmEntityMetadata -LogicalName $systemTable -Filter ([Microsoft.Xrm.Sdk.Metadata.EntityFilters]::Entity);
if ($systemMetadata.IsCustomizable.Value) {
    Write-Host "  [SKIP] '$systemTable' is customizable on this instance" -ForegroundColor Yellow;
}
else {
    $systemError = $null;
    try {
        Set-XrmTableIcon -XrmClient $Global:XrmClient -EntityLogicalName $systemTable -WebResourceName $webResourceName -PublishChanges $false | Out-Null;
    }
    catch {
        $systemError = $_.Exception.Message;
    }
    Assert-Test "Not customizable table raises an actionable error" {
        $systemError -like "*$systemTable*not customizable*";
    };

    $skipped = @(Set-XrmTableIcon -XrmClient $Global:XrmClient -EntityLogicalName $systemTable -WebResourceName $webResourceName -PublishChanges $false -SkipSystemTables -WarningAction SilentlyContinue);
    Assert-Test "-SkipSystemTables skips it without error" {
        $skipped.Count -eq 0;
    };
}

Write-Section 'Cleanup';

if ($tableCreated) {
    $Global:XrmClient | Remove-XrmTable -LogicalName $tableName | Out-Null;
}
if ($null -ne $webResource -and $webResource.Id -ne [Guid]::Empty) {
    $Global:XrmClient | Remove-XrmRecord -LogicalName 'webresource' -Id $webResource.Id | Out-Null;
}
if (Test-Path $svgFilePath) {
    Remove-Item -Path $svgFilePath -Force;
}

Assert-Test 'Temporary SVG file deleted' {
    -not (Test-Path $svgFilePath);
};

Write-TestSummary;