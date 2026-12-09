<#
    Integration Test: Update-XrmRollupField (CalculateRollupField)
    The module does not create rollup columns: the test looks for one on account at run time (column metadata SourceType = 2)
    and reports a skip when there is none. It recalculates the column on a test account and reads back the value, the
    calculation state (<column>_state) and date (<column>_date) stored on the row. The account is deleted at the end.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$suffix = Get-Random -Minimum 10000 -Maximum 99999;
$accountId = $null;

try {
    # ============================================================
    # Rollup column of account
    # ============================================================
    Write-Section "Find a rollup column";

    $accountMetadata = Get-XrmEntityMetadata -XrmClient $Global:XrmClient -LogicalName "account" -Filter Attributes;
    $attributeNames = @($accountMetadata.Attributes | ForEach-Object { $_.LogicalName });
    # The rollup column itself, with its companion state and date columns (a currency rollup also has a _base column)
    $rollups = @($accountMetadata.Attributes | Where-Object {
            $_.SourceType -eq 2 -and $null -eq $_.AttributeOf -and $attributeNames -contains "$($_.LogicalName)_state" -and $attributeNames -contains "$($_.LogicalName)_date"
        } | Sort-Object { $_.LogicalName });
    $rollup = $rollups | Select-Object -First 1;

    if (-not $rollup) {
        Write-Host "  [SKIP] No rollup column on account: Update-XrmRollupField not run" -ForegroundColor Yellow;
        Assert-Test "Update-XrmRollupField - skipped (no rollup column on account)" { $true };
    }
    else {
        $fieldName = $rollup.LogicalName;
        Assert-Test "Rollup column found on account: $fieldName ($($rollup.AttributeType); $($rollups.Count) found)" { $true };

        Write-Section "Setup";
        $accountId = $Global:XrmClient | Add-XrmRecord -Record (New-XrmEntity -LogicalName "account" -Attributes @{ name = "PDO rollup $suffix" });
        $accountRef = New-XrmEntityReference -LogicalName "account" -Id $accountId;
        Assert-Test "Test account created" { $null -ne $accountId };

        $before = Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName "account" -Id $accountId -Columns "${fieldName}_state", "${fieldName}_date" -AsEntity;
        $stateBefore = $before | Get-XrmAttributeValue -Name "${fieldName}_state" -Raw;
        Assert-Test "Before: never calculated (state '$stateBefore', no date)" { $stateBefore -ne 1 -and $null -eq ($before | Get-XrmAttributeValue -Name "${fieldName}_date") };

        # ============================================================
        # Update-XrmRollupField
        # ============================================================
        Write-Section "Update-XrmRollupField";

        $result = Update-XrmRollupField -XrmClient $Global:XrmClient -RecordReference $accountRef -FieldName $fieldName;
        $resultValue = if ($result) { $result | Get-XrmAttributeValue -Name $fieldName -Raw } else { $null };
        Assert-Test "Entity returned for the account, with the column (value '$resultValue')" {
            $result -is [Microsoft.Xrm.Sdk.Entity] -and $result.Id -eq $accountId -and $result.Attributes.ContainsKey($fieldName);
        };

        $after = Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName "account" -Id $accountId -Columns $fieldName, "${fieldName}_state", "${fieldName}_date" -AsEntity;
        $stateAfter = $after | Get-XrmAttributeValue -Name "${fieldName}_state" -Raw;
        $dateAfter = $after | Get-XrmAttributeValue -Name "${fieldName}_date";
        $storedValue = $after | Get-XrmAttributeValue -Name $fieldName -Raw;
        Assert-Test "Stored on the row: state Calculated (1, read $stateAfter), calculation date ($dateAfter), value returned ($storedValue)" {
            $stateAfter -eq 1 -and $null -ne $dateAfter -and "$storedValue" -eq "$resultValue";
        };

        $whatIfResult = Update-XrmRollupField -XrmClient $Global:XrmClient -RecordReference $accountRef -FieldName $fieldName -WhatIf -ErrorVariable whatIfErrors;
        Assert-Test "-WhatIf: nothing returned, no error" { $null -eq $whatIfResult -and $whatIfErrors.Count -eq 0 };

        # ============================================================
        # Errors
        # ============================================================
        Write-Section "Errors";

        $notRollupError = $null;
        try { Update-XrmRollupField -XrmClient $Global:XrmClient -RecordReference $accountRef -FieldName "name" -ErrorAction Stop | Out-Null; } catch { $notRollupError = $_.Exception.Message; }
        Assert-Test "Column that is not a rollup: error ($notRollupError)" { $null -ne $notRollupError };

        $missingRecordError = $null;
        try { Update-XrmRollupField -XrmClient $Global:XrmClient -RecordReference (New-XrmEntityReference -LogicalName "account" -Id ([Guid]::NewGuid())) -FieldName $fieldName -ErrorAction Stop | Out-Null; } catch { $missingRecordError = $_.Exception.Message; }
        Assert-Test "Unknown row: error ($missingRecordError)" { $null -ne $missingRecordError };
    }
}
finally {
    # ============================================================
    # Cleanup
    # ============================================================
    if ($accountId) {
        Write-Section "Cleanup";
        try { $Global:XrmClient | Remove-XrmRecord -LogicalName "account" -Id $accountId -IfExists; } catch { Write-Host "  Cleanup failed: $($_.Exception.Message)" -ForegroundColor Red; }
        Assert-Test "Test account removed" { $null -eq (Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName "account" -Id $accountId -Columns "name" -IfExists) };
    }
}

Write-TestSummary;
