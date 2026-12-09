<#
    Integration Test: option order and status reasons
    Set-XrmOptionSetOrder on a local choice column (-EntityLogicalName -AttributeLogicalName) and on a global option set (-OptionSetName),
    Add-XrmStatusValue (value given by the platform, then an explicit -Value on the Inactive state).
    Works on a temporary table and a temporary global option set, both deleted at the end.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$prefix = "new";
$suffix = Get-Random -Minimum 10000 -Maximum 99999;
$tableName = "${prefix}_pdoorder$suffix";
$choiceName = "${prefix}_category";
$globalName = "${prefix}_pdoorderos$suffix";
$tableCreated = $false;
$globalCreated = $false;

function Get-TestOptionValues {
    param($Options)
    return (@($Options | ForEach-Object { $_.Value }) -join ",");
}

function Get-TestOptionText {
    param($Option)
    return ($Option.Label.LocalizedLabels | Where-Object { $_.LanguageCode -eq 1033 } | Select-Object -First 1).Label;
}

try {
    # ============================================================
    # Setup: table with a local choice column, global option set
    # ============================================================
    Write-Section "Setup";

    $Global:XrmClient | Add-XrmTable -LogicalName $tableName -DisplayName "PDO order $suffix" -PluralName "PDO orders" `
        -PrimaryAttributeSchemaName "${prefix}_name" -PrimaryAttributeDisplayName "Name" | Out-Null;
    $tableCreated = Test-XrmTable -XrmClient $Global:XrmClient -LogicalName $tableName;
    Assert-Test "Temporary table $tableName created" { $tableCreated };

    $localOptions = @(
        (New-XrmOption -Value 100000000 -Label (New-XrmLabel -Text "Alpha")),
        (New-XrmOption -Value 100000001 -Label (New-XrmLabel -Text "Bravo")),
        (New-XrmOption -Value 100000002 -Label (New-XrmLabel -Text "Charlie"))
    );
    $choiceColumn = New-XrmChoiceColumn -LogicalName $choiceName -SchemaName "${prefix}_Category" -DisplayName "Category" -Options $localOptions;
    $Global:XrmClient | Add-XrmColumn -EntityLogicalName $tableName -Attribute $choiceColumn | Out-Null;
    $choice = Get-XrmColumn -XrmClient $Global:XrmClient -EntityLogicalName $tableName -LogicalName $choiceName -MetadataType ([Microsoft.Xrm.Sdk.Metadata.PicklistAttributeMetadata]) -IfExists;
    Assert-Test "Local choice column created, options in creation order ($(Get-TestOptionValues -Options $choice.OptionSet.Options))" {
        (Get-TestOptionValues -Options $choice.OptionSet.Options) -eq "100000000,100000001,100000002";
    };

    $globalOptions = @(
        (New-XrmOption -Value 100000010 -Label (New-XrmLabel -Text "One")),
        (New-XrmOption -Value 100000011 -Label (New-XrmLabel -Text "Two")),
        (New-XrmOption -Value 100000012 -Label (New-XrmLabel -Text "Three"))
    );
    Add-XrmGlobalOptionSet -XrmClient $Global:XrmClient -Name $globalName -DisplayName (New-XrmLabel -Text "PDO order $suffix") -Options $globalOptions | Out-Null;
    $globalCreated = Test-XrmGlobalOptionSet -XrmClient $Global:XrmClient -Name $globalName;
    Assert-Test "Temporary global option set $globalName created" { $globalCreated };

    # ============================================================
    # Set-XrmOptionSetOrder
    # ============================================================
    Write-Section "Set-XrmOptionSetOrder (local choice column)";

    $localOrder = @(100000002, 100000000, 100000001);
    $orderResponse = Set-XrmOptionSetOrder -XrmClient $Global:XrmClient -EntityLogicalName $tableName -AttributeLogicalName $choiceName -Values $localOrder;
    Assert-Test "OrderOption response returned" { $orderResponse -is [Microsoft.Xrm.Sdk.OrganizationResponse] -and $orderResponse.ResponseName -eq "OrderOption" };
    $choice = Get-XrmColumn -XrmClient $Global:XrmClient -EntityLogicalName $tableName -LogicalName $choiceName -MetadataType ([Microsoft.Xrm.Sdk.Metadata.PicklistAttributeMetadata]);
    $readLocal = Get-TestOptionValues -Options $choice.OptionSet.Options;
    Assert-Test "Options read back in the new order ($readLocal), labels kept" {
        $readLocal -eq ($localOrder -join ",") -and (Get-TestOptionText -Option $choice.OptionSet.Options[0]) -eq "Charlie";
    };

    $whatIfResponse = Set-XrmOptionSetOrder -XrmClient $Global:XrmClient -EntityLogicalName $tableName -AttributeLogicalName $choiceName -Values @(100000000, 100000001, 100000002) -WhatIf -ErrorVariable whatIfErrors;
    $choice = Get-XrmColumn -XrmClient $Global:XrmClient -EntityLogicalName $tableName -LogicalName $choiceName -MetadataType ([Microsoft.Xrm.Sdk.Metadata.PicklistAttributeMetadata]);
    Assert-Test "-WhatIf: nothing returned, no error, order unchanged" {
        $null -eq $whatIfResponse -and $whatIfErrors.Count -eq 0 -and (Get-TestOptionValues -Options $choice.OptionSet.Options) -eq ($localOrder -join ",");
    };

    Write-Section "Set-XrmOptionSetOrder (global option set)";

    $globalOrder = @(100000012, 100000011, 100000010);
    Set-XrmOptionSetOrder -XrmClient $Global:XrmClient -OptionSetName $globalName -Values $globalOrder | Out-Null;
    $globalSet = Get-XrmGlobalOptionSet -XrmClient $Global:XrmClient -Name $globalName;
    $readGlobal = Get-TestOptionValues -Options $globalSet.Options;
    Assert-Test "-OptionSetName: options read back in the new order ($readGlobal)" { $readGlobal -eq ($globalOrder -join ",") };

    $partialError = $null;
    try { Set-XrmOptionSetOrder -XrmClient $Global:XrmClient -OptionSetName $globalName -Values @(100000010, 100000011) -ErrorAction Stop | Out-Null; } catch { $partialError = $_.Exception.Message; }
    $globalSet = Get-XrmGlobalOptionSet -XrmClient $Global:XrmClient -Name $globalName;
    Assert-Test "Values missing from the list: error, order unchanged ($partialError)" { $null -ne $partialError -and (Get-TestOptionValues -Options $globalSet.Options) -eq ($globalOrder -join ",") };

    # ============================================================
    # Add-XrmStatusValue
    # ============================================================
    Write-Section "Add-XrmStatusValue";

    $statusResponse = Add-XrmStatusValue -XrmClient $Global:XrmClient -EntityLogicalName $tableName -Label "Waiting" -StateCode 0;
    $waitingValue = $statusResponse.Results["NewOptionValue"];
    Assert-Test "InsertStatusValue response with the new value ($waitingValue)" { $statusResponse.ResponseName -eq "InsertStatusValue" -and $waitingValue -gt 0 };

    $explicitValue = 100000050;
    $explicitResponse = Add-XrmStatusValue -XrmClient $Global:XrmClient -EntityLogicalName $tableName -AttributeLogicalName "statuscode" -Label "Archived" -StateCode 1 -Value $explicitValue;
    Assert-Test "-Value: the given value returned ($($explicitResponse.Results["NewOptionValue"]))" { $explicitResponse.Results["NewOptionValue"] -eq $explicitValue };

    $status = Get-XrmColumn -XrmClient $Global:XrmClient -EntityLogicalName $tableName -LogicalName "statuscode" -MetadataType ([Microsoft.Xrm.Sdk.Metadata.StatusAttributeMetadata]);
    $waiting = $status.OptionSet.Options | Where-Object { $_.Value -eq $waitingValue } | Select-Object -First 1;
    $archived = $status.OptionSet.Options | Where-Object { $_.Value -eq $explicitValue } | Select-Object -First 1;
    Assert-Test "Read back: 'Waiting' under Active (state $($waiting.State))" { $null -ne $waiting -and $waiting.State -eq 0 -and (Get-TestOptionText -Option $waiting) -eq "Waiting" };
    Assert-Test "Read back: 'Archived' under Inactive (state $($archived.State))" { $null -ne $archived -and $archived.State -eq 1 -and (Get-TestOptionText -Option $archived) -eq "Archived" };

    $rowId = $Global:XrmClient | Add-XrmRecord -Record (New-XrmEntity -LogicalName $tableName -Attributes @{ "${prefix}_name" = "Row $suffix"; statuscode = (New-XrmOptionSetValue -Value $waitingValue) });
    $row = Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName $tableName -Id $rowId -Columns "statuscode";
    Assert-Test "A row takes the new status reason ($($row.statuscode))" { ($row | Get-XrmAttributeValue -Name "statuscode" -Raw) -eq $waitingValue };

    $stateError = $null;
    try { Add-XrmStatusValue -XrmClient $Global:XrmClient -EntityLogicalName $tableName -Label "Nowhere" -StateCode 9 -ErrorAction Stop | Out-Null; } catch { $stateError = $_.Exception.Message; }
    Assert-Test "Unknown state code: error ($stateError)" { $null -ne $stateError };
}
finally {
    # ============================================================
    # Cleanup
    # ============================================================
    Write-Section "Cleanup";
    if ($tableCreated -or (Test-XrmTable -XrmClient $Global:XrmClient -LogicalName $tableName)) {
        try { $Global:XrmClient | Remove-XrmTable -LogicalName $tableName | Out-Null; } catch { Write-Host "  Cleanup failed: $($_.Exception.Message)" -ForegroundColor Red; }
    }
    if ($globalCreated -or (Test-XrmGlobalOptionSet -XrmClient $Global:XrmClient -Name $globalName)) {
        try { $Global:XrmClient | Remove-XrmGlobalOptionSet -Name $globalName | Out-Null; } catch { Write-Host "  Cleanup failed: $($_.Exception.Message)" -ForegroundColor Red; }
    }
    Assert-Test "Temporary table and global option set removed" {
        -not (Test-XrmTable -XrmClient $Global:XrmClient -LogicalName $tableName) -and -not (Test-XrmGlobalOptionSet -XrmClient $Global:XrmClient -Name $globalName);
    };
}

Write-TestSummary;
