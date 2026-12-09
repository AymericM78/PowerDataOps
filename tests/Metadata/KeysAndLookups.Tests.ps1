<#
    Integration Test: Add-XrmAlternateKey, Get-XrmAlternateKey, Remove-XrmAlternateKey, Add-XrmPolymorphicLookup
    On a test table created and deleted by the test. The alternate key index is built by a system job: the record read by key waits
    for it (up to 3 minutes) and reports a skip when it is not active in time.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$prefix = "new";
$suffix = Get-Random -Minimum 10000 -Maximum 99999;
$tableName = "${prefix}_pdokey$suffix";
$keyName = "${prefix}_pdokeycode$suffix";

try {
    Write-Section "Test table";
    $Global:XrmClient | Add-XrmTable -LogicalName $tableName -DisplayName "PDO keys $suffix" -PluralName "PDO keys" -PrimaryAttributeSchemaName "${prefix}_name" -PrimaryAttributeDisplayName "Name" | Out-Null;
    $code = New-XrmStringColumn -LogicalName "${prefix}_code" -SchemaName "${prefix}_Code" -DisplayName "Code" -MaxLength 50;
    $Global:XrmClient | Add-XrmColumn -EntityLogicalName $tableName -Attribute $code | Out-Null;
    Assert-Test "Table and code column created" { (Test-XrmTable -XrmClient $Global:XrmClient -LogicalName $tableName) -and (Test-XrmColumn -XrmClient $Global:XrmClient -EntityLogicalName $tableName -LogicalName "${prefix}_code") };

    # ============================================================
    # Alternate key
    # ============================================================
    Write-Section "Add-XrmAlternateKey / Get-XrmAlternateKey / Remove-XrmAlternateKey";
    $key = [Microsoft.Xrm.Sdk.Metadata.EntityKeyMetadata]::new();
    $key.LogicalName = $keyName;
    $key.SchemaName = "${prefix}_PdoKeyCode$suffix";
    $key.DisplayName = New-XrmLabel -Text "PDO code key";
    $key.KeyAttributes = [string[]]@("${prefix}_code");

    $whatIfOutput = Add-XrmAlternateKey -XrmClient $Global:XrmClient -EntityLogicalName $tableName -EntityKeyMetadata $key -WhatIf -ErrorVariable whatIfErrors;
    Assert-Test "Add-XrmAlternateKey -WhatIf: nothing returned, no error, no key" {
        $null -eq $whatIfOutput -and $whatIfErrors.Count -eq 0 -and $null -eq (Get-XrmAlternateKey -XrmClient $Global:XrmClient -EntityLogicalName $tableName -LogicalName $keyName -IfExists);
    };

    $addResponse = $Global:XrmClient | Add-XrmAlternateKey -EntityLogicalName $tableName -EntityKeyMetadata $key;
    Assert-Test "Add-XrmAlternateKey (client from the pipeline): response with the key id" { $null -ne $addResponse -and [Guid]$addResponse.Results["EntityKeyId"] -ne [Guid]::Empty };

    $readKey = Get-XrmAlternateKey -XrmClient $Global:XrmClient -EntityLogicalName $tableName -LogicalName $keyName;
    Assert-Test "Get-XrmAlternateKey: key on the code column ($($readKey.EntityKeyIndexStatus))" { $null -ne $readKey -and $readKey.LogicalName -eq $keyName -and @($readKey.KeyAttributes) -contains "${prefix}_code" };

    # The index is built by a system job
    $deadline = [DateTime]::UtcNow.AddMinutes(3);
    while ("$($readKey.EntityKeyIndexStatus)" -eq "Pending" -or "$($readKey.EntityKeyIndexStatus)" -eq "InProgress") {
        if ([DateTime]::UtcNow -gt $deadline) { break; }
        Start-Sleep -Seconds 10;
        $readKey = Get-XrmAlternateKey -XrmClient $Global:XrmClient -EntityLogicalName $tableName -LogicalName $keyName;
    }
    if ("$($readKey.EntityKeyIndexStatus)" -eq "Active") {
        $rowId = Add-XrmRecord -XrmClient $Global:XrmClient -Record (New-XrmEntity -LogicalName $tableName -Attributes @{ "${prefix}_name" = "Row $suffix"; "${prefix}_code" = "C$suffix" });
        $byKey = Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName $tableName -Key "${prefix}_code" -Value "C$suffix" -Columns "${prefix}_name";
        Assert-Test "Row read by the alternate key" { $null -ne $byKey -and $byKey.Id -eq $rowId };
    }
    else {
        Write-Host "  [SKIP] key index not active after 3 minutes ($($readKey.EntityKeyIndexStatus)): row read by key not checked" -ForegroundColor Yellow;
    }

    $removeResponse = Remove-XrmAlternateKey -XrmClient $Global:XrmClient -EntityLogicalName $tableName -LogicalName $keyName;
    Assert-Test "Remove-XrmAlternateKey: response returned, key gone" {
        $null -ne $removeResponse -and $null -eq (Get-XrmAlternateKey -XrmClient $Global:XrmClient -EntityLogicalName $tableName -LogicalName $keyName -IfExists);
    };

    # ============================================================
    # Polymorphic lookup
    # ============================================================
    Write-Section "Add-XrmPolymorphicLookup";
    $lookup = [Microsoft.Xrm.Sdk.Metadata.LookupAttributeMetadata]::new();
    $lookup.SchemaName = "${prefix}_PdoRegardingId";
    $lookup.LogicalName = "${prefix}_pdoregardingid";
    $lookup.DisplayName = New-XrmLabel -Text "PDO regarding";
    $relationships = foreach ($target in "account", "contact") {
        $relationship = [Microsoft.Xrm.Sdk.Metadata.OneToManyRelationshipMetadata]::new();
        $relationship.SchemaName = "${prefix}_${target}_pdoregarding$suffix";
        $relationship.ReferencedEntity = $target;
        $relationship.ReferencingEntity = $tableName;
        $relationship;
    }

    $whatIfOutput = Add-XrmPolymorphicLookup -XrmClient $Global:XrmClient -Lookup $lookup -OneToManyRelationships $relationships -WhatIf -ErrorVariable whatIfErrors;
    Assert-Test "Add-XrmPolymorphicLookup -WhatIf: nothing returned, no error, no column" {
        $null -eq $whatIfOutput -and $whatIfErrors.Count -eq 0 -and -not (Test-XrmColumn -XrmClient $Global:XrmClient -EntityLogicalName $tableName -LogicalName "${prefix}_pdoregardingid");
    };

    $lookupResponse = Add-XrmPolymorphicLookup -XrmClient $Global:XrmClient -Lookup $lookup -OneToManyRelationships $relationships;
    Assert-Test "Add-XrmPolymorphicLookup: response with the column id" { $null -ne $lookupResponse -and [Guid]$lookupResponse.Results["AttributeId"] -ne [Guid]::Empty };
    $regarding = Get-XrmColumn -XrmClient $Global:XrmClient -EntityLogicalName $tableName -LogicalName "${prefix}_pdoregardingid";
    Assert-Test "Lookup column targets account and contact ($(@($regarding.Targets) -join ', '))" {
        $null -ne $regarding -and @($regarding.Targets).Count -eq 2 -and @($regarding.Targets) -contains "account" -and @($regarding.Targets) -contains "contact";
    };

    $contactId = Add-XrmRecord -XrmClient $Global:XrmClient -Record (New-XrmEntity -LogicalName "contact" -Attributes @{ lastname = (Get-TestName -Prefix "Regarding") });
    try {
        $rowId = Add-XrmRecord -XrmClient $Global:XrmClient -Record (New-XrmEntity -LogicalName $tableName -Attributes @{ "${prefix}_name" = "Regarding $suffix"; "${prefix}_pdoregardingid" = (New-XrmEntityReference -LogicalName "contact" -Id $contactId) });
        $row = Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName $tableName -Id $rowId -Columns "${prefix}_pdoregardingid";
        $regardingValue = $row | Get-XrmRowValue -Name "${prefix}_pdoregardingid";
        Assert-Test "Row with a contact in the polymorphic lookup" { $null -ne $regardingValue -and $regardingValue.LogicalName -eq "contact" -and $regardingValue.Id -eq $contactId };
    }
    finally {
        Remove-XrmRecord -XrmClient $Global:XrmClient -LogicalName "contact" -Id $contactId -IfExists;
    }
}
finally {
    Write-Section "Cleanup";
    try { $Global:XrmClient | Remove-XrmTable -LogicalName $tableName | Out-Null; } catch { Write-Host "  Cleanup failed: $($_.Exception.Message)" -ForegroundColor Red; }
}
Assert-Test "Test table removed" { -not (Test-XrmTable -XrmClient $Global:XrmClient -LogicalName $tableName) };

Write-TestSummary;
