<#
    Integration Test: Audit (defect batch 17, S5 and S6)
    Get-XrmAuditHistory: every page read (-PageSize), old and new values, latest first, column filter with case ignored,
    record without audit. Get-XrmAuditPartitions: no error (empty list on Dataverse).
    The organization audit is turned on for the test and restored; the audited table is temporary.
    Audit records are written asynchronously: the test waits until the updates are listed.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

Write-Section "Get-XrmAuditPartitions";
$partitionErrors = $null;
$partitions = @($Global:XrmClient | Get-XrmAuditPartitions -ErrorVariable partitionErrors);
Assert-Test "Get-XrmAuditPartitions: no error ($($partitions.Count) partition(s))" { -not $partitionErrors };

Write-Section "Setup: organization audit and audited table";
$organization = $Global:XrmClient | Get-XrmMultipleRecords -Query (New-XrmQueryExpression -LogicalName "organization" -Columns "isauditenabled") -AsEntity | Select-Object -First 1;
$organizationAudit = [bool]$organization["isauditenabled"];
$suffix = Get-Random -Minimum 10000 -Maximum 99999;
$tableName = "new_pdoaudit$suffix";
$tableCreated = $false;

try {
    if (-not $organizationAudit) {
        $Global:XrmClient | Update-XrmRecord -Record (New-XrmEntity -LogicalName "organization" -Id $organization.Id -Attributes @{ isauditenabled = $true });
    }
    $Global:XrmClient | Add-XrmTable -LogicalName $tableName -DisplayName "PDO audit $suffix" -PluralName "PDO audits $suffix" -PrimaryAttributeSchemaName "new_name" -PrimaryAttributeDisplayName "Name" -IsAuditEnabled $true | Out-Null;
    $tableCreated = $true;
    Assert-Test "Audited table created" { $Global:XrmClient | Test-XrmTable -LogicalName $tableName };

    Write-Section "Get-XrmAuditHistory";
    $recordId = $Global:XrmClient | Add-XrmRecord -Record (New-XrmEntity -LogicalName $tableName -Attributes @{ new_name = "v0" });
    $recordReference = New-XrmEntityReference -LogicalName $tableName -Id $recordId;
    foreach ($index in 1..3) {
        $Global:XrmClient | Update-XrmRecord -Record (New-XrmEntity -LogicalName $tableName -Id $recordId -Attributes @{ new_name = "v$index" });
    }

    # Asynchronous audit: up to 2 minutes for the 3 updates
    $history = @();
    $deadline = (Get-Date).AddMinutes(2);
    do {
        Start-Sleep -Seconds 5;
        $history = @(Get-XrmAuditHistory -XrmClient $Global:XrmClient -RecordReference $recordReference -AttributeFilter "new_name");
        $updates = @($history | Where-Object { $_.OldValue -like "v*" });
    } while ($updates.Count -lt 3 -and (Get-Date) -lt $deadline);
    Write-Host "  $($history.Count) change(s) listed, $($updates.Count) update(s)" -ForegroundColor Gray;

    Assert-Test "The 3 updates are listed with their old and new values" {
        @($updates | Where-Object { $_.OldValue -eq "v0" -and $_.NewValue -eq "v1" }).Count -eq 1 -and
        @($updates | Where-Object { $_.OldValue -eq "v1" -and $_.NewValue -eq "v2" }).Count -eq 1 -and
        @($updates | Where-Object { $_.OldValue -eq "v2" -and $_.NewValue -eq "v3" }).Count -eq 1
    };
    Assert-Test "Latest change first" { $history[0].NewValue -eq "v3" };
    Assert-Test "Output properties: AttributeName, ObjectId, Key, User, Operation" {
        $history[0].AttributeName -eq "new_name" -and $history[0].ObjectId -eq $recordId -and $history[0].Key -eq $recordId -and $history[0].User -and $history[0].Operation
    };

    $paged = @(Get-XrmAuditHistory -XrmClient $Global:XrmClient -RecordReference $recordReference -AttributeFilter "new_name" -PageSize 1);
    Assert-Test "-PageSize 1: every page read, same changes ($($paged.Count) / $($history.Count))" {
        $paged.Count -eq $history.Count -and (($paged | ForEach-Object { $_.Id }) -join ",") -eq (($history | ForEach-Object { $_.Id }) -join ",")
    };

    $upperCase = @(Get-XrmAuditHistory -XrmClient $Global:XrmClient -RecordReference $recordReference -AttributeFilter "NEW_NAME");
    Assert-Test "-AttributeFilter: case ignored" { $upperCase.Count -eq $history.Count };

    $otherColumn = @(Get-XrmAuditHistory -XrmClient $Global:XrmClient -RecordReference $recordReference -AttributeFilter "new_other");
    Assert-Test "-AttributeFilter on another column: nothing" { $otherColumn.Count -eq 0 };

    $piped = @($recordReference | Get-XrmAuditHistory -XrmClient $Global:XrmClient -AttributeFilter "new_name");
    Assert-Test "Reference given through the pipeline" { $piped.Count -eq $history.Count };

    $missingErrors = $null;
    $missing = @(Get-XrmAuditHistory -XrmClient $Global:XrmClient -RecordReference (New-XrmEntityReference -LogicalName $tableName -Id ([Guid]::NewGuid())) -ErrorVariable missingErrors);
    Assert-Test "Record without audit: nothing returned ($($missingErrors.Count) error(s))" { $missing.Count -eq 0 };
}
catch {
    Assert-Test "Audit test ran without error ($($_.Exception.Message))" { $false };
}
finally {
    Write-Section "Cleanup";
    if (-not $organizationAudit) {
        $Global:XrmClient | Update-XrmRecord -Record (New-XrmEntity -LogicalName "organization" -Id $organization.Id -Attributes @{ isauditenabled = $false });
    }
    $restored = $Global:XrmClient | Get-XrmMultipleRecords -Query (New-XrmQueryExpression -LogicalName "organization" -Columns "isauditenabled") -AsEntity | Select-Object -First 1;
    Assert-Test "Organization audit restored ($organizationAudit)" { [bool]$restored["isauditenabled"] -eq $organizationAudit };
    if ($tableCreated) {
        try { $Global:XrmClient | Remove-XrmTable -LogicalName $tableName | Out-Null; } catch { }
        Assert-Test "Audited table deleted" { -not ($Global:XrmClient | Test-XrmTable -LogicalName $tableName) };
    }
}

Write-TestSummary;
