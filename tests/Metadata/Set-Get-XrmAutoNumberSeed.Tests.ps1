<#
    Integration Test: Set-XrmAutoNumberSeed / Get-XrmAutoNumberSeed
    A temporary table gets an auto-number column (New-XrmAutoNumberColumn, Add-XrmColumn); its seed is read, changed and read back,
    and the next row created takes the new seed. The table is deleted at the end.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$prefix = "new";
$suffix = Get-Random -Minimum 10000 -Maximum 99999;
$tableName = "${prefix}_pdoautonum$suffix";
$columnName = "${prefix}_number";
$format = "PDO-{SEQNUM:6}";
$tableCreated = $false;

try {
    # ============================================================
    # Setup: table and auto-number column
    # ============================================================
    Write-Section "Setup";

    $Global:XrmClient | Add-XrmTable -LogicalName $tableName -DisplayName "PDO auto-number $suffix" -PluralName "PDO auto-numbers" `
        -PrimaryAttributeSchemaName "${prefix}_name" -PrimaryAttributeDisplayName "Name" | Out-Null;
    $tableCreated = Test-XrmTable -XrmClient $Global:XrmClient -LogicalName $tableName;
    Assert-Test "Temporary table $tableName created" { $tableCreated };

    $autoNumberColumn = New-XrmAutoNumberColumn -LogicalName $columnName -SchemaName "${prefix}_Number" -DisplayName "Number" -AutoNumberFormat $format -MaxLength 20;
    $Global:XrmClient | Add-XrmColumn -EntityLogicalName $tableName -Attribute $autoNumberColumn | Out-Null;
    $column = Get-XrmColumn -XrmClient $Global:XrmClient -EntityLogicalName $tableName -LogicalName $columnName -IfExists;
    Assert-Test "Auto-number column created with its format ('$($column.AutoNumberFormat)')" {
        $column -is [Microsoft.Xrm.Sdk.Metadata.StringAttributeMetadata] -and $column.AutoNumberFormat -eq $format;
    };

    # ============================================================
    # Get-XrmAutoNumberSeed
    # ============================================================
    Write-Section "Get-XrmAutoNumberSeed";

    $initialSeed = Get-XrmAutoNumberSeed -XrmClient $Global:XrmClient -EntityLogicalName $tableName -AttributeLogicalName $columnName;
    Assert-Test "Initial seed read: a positive Int64 ($initialSeed)" { $initialSeed -is [long] -and $initialSeed -gt 0 };

    # ============================================================
    # Set-XrmAutoNumberSeed
    # ============================================================
    Write-Section "Set-XrmAutoNumberSeed";

    $newSeed = [long]($initialSeed + 4000);
    $setResponse = Set-XrmAutoNumberSeed -XrmClient $Global:XrmClient -EntityLogicalName $tableName -AttributeLogicalName $columnName -Value $newSeed;
    Assert-Test "SetAutoNumberSeed response returned" { $setResponse -is [Microsoft.Xrm.Sdk.OrganizationResponse] -and $setResponse.ResponseName -eq "SetAutoNumberSeed" };

    $readSeed = Get-XrmAutoNumberSeed -XrmClient $Global:XrmClient -EntityLogicalName $tableName -AttributeLogicalName $columnName;
    Assert-Test "Seed read back: $readSeed (expected $newSeed)" { $readSeed -eq $newSeed };

    $rowId = $Global:XrmClient | Add-XrmRecord -Record (New-XrmEntity -LogicalName $tableName -Attributes @{ "${prefix}_name" = "Row $suffix" });
    $row = Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName $tableName -Id $rowId -Columns $columnName;
    $expectedNumber = "PDO-{0:D6}" -f $newSeed;
    Assert-Test "Next row numbered from the new seed: '$($row.$columnName)' (expected '$expectedNumber')" { $row.$columnName -eq $expectedNumber };

    $whatIfResponse = Set-XrmAutoNumberSeed -XrmClient $Global:XrmClient -EntityLogicalName $tableName -AttributeLogicalName $columnName -Value 1 -WhatIf -ErrorVariable whatIfErrors;
    $seedAfterWhatIf = Get-XrmAutoNumberSeed -XrmClient $Global:XrmClient -EntityLogicalName $tableName -AttributeLogicalName $columnName;
    Assert-Test "-WhatIf: nothing returned, no error, seed unchanged ($seedAfterWhatIf)" { $null -eq $whatIfResponse -and $whatIfErrors.Count -eq 0 -and $seedAfterWhatIf -eq $newSeed };

    # ============================================================
    # Errors
    # ============================================================
    Write-Section "Errors";

    $missingError = $null;
    try { Get-XrmAutoNumberSeed -XrmClient $Global:XrmClient -EntityLogicalName $tableName -AttributeLogicalName "${prefix}_missing" -ErrorAction Stop | Out-Null; } catch { $missingError = $_.Exception.Message; }
    Assert-Test "Get on an unknown column: error ($missingError)" { $null -ne $missingError };
}
finally {
    # ============================================================
    # Cleanup
    # ============================================================
    Write-Section "Cleanup";
    if ($tableCreated -or (Test-XrmTable -XrmClient $Global:XrmClient -LogicalName $tableName)) {
        try { $Global:XrmClient | Remove-XrmTable -LogicalName $tableName | Out-Null; } catch { Write-Host "  Cleanup failed: $($_.Exception.Message)" -ForegroundColor Red; }
    }
    Assert-Test "Temporary table removed" { -not (Test-XrmTable -XrmClient $Global:XrmClient -LogicalName $tableName) };
}

Write-TestSummary;
