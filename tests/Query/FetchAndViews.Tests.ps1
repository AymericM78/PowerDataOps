<#
    Integration Test: Get-XrmQueryFromFetch, Get-XrmRecordsFromView
    Three accounts of the test (unique name prefix) and two system views of the test are created, then deleted.
    Get-XrmQueryFromFetch: columns, conditions and order converted, the query runs and can be extended; a FetchXml the platform cannot read
    raises one error (checked in a runspace with no try block, where the statement-terminating errors that follow are visible).
    Get-XrmRecordsFromView: rows of the view query; unknown name and two views of the same name raise an error.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$prefix = Get-TestName -Prefix "FetchView";
$accountIds = [System.Collections.Generic.List[Guid]]::new();
$viewIds = [System.Collections.Generic.List[Guid]]::new();

Write-Section "Setup";
foreach ($i in 1..3) {
    $accountId = $Global:XrmClient | Add-XrmRecord -Record (New-XrmEntity -LogicalName "account" -Attributes @{ name = "$prefix-$i"; numberofemployees = $i * 10 });
    if ($accountId) { $accountIds.Add($accountId); }
}
Assert-Test "Three test accounts created" { $accountIds.Count -eq 3 };

try {
    # ============================================================
    Write-Section "Get-XrmQueryFromFetch";
    # ============================================================
    $fetchXml = "<fetch><entity name='account'><attribute name='name' /><attribute name='numberofemployees' /><filter type='and'><condition attribute='name' operator='like' value='$prefix-%' /><condition attribute='numberofemployees' operator='ge' value='20' /></filter><order attribute='name' descending='true' /></entity></fetch>";
    $query = $Global:XrmClient | Get-XrmQueryFromFetch -FetchXml $fetchXml;
    Assert-Test "QueryExpression of the table returned" { $query -is [Microsoft.Xrm.Sdk.Query.QueryExpression] -and $query.EntityName -eq "account" };
    Assert-Test "Columns converted (name, numberofemployees)" { -not $query.ColumnSet.AllColumns -and ((@($query.ColumnSet.Columns) | Sort-Object) -join ",") -eq "name,numberofemployees" };
    $conditions = @($query.Criteria.Conditions) + @($query.Criteria.Filters | ForEach-Object { $_.Conditions });
    Assert-Test "Conditions converted (like, ge)" {
        @($conditions | Where-Object { $_.AttributeName -eq "name" -and $_.Operator -eq [Microsoft.Xrm.Sdk.Query.ConditionOperator]::Like }).Count -eq 1 -and
        @($conditions | Where-Object { $_.AttributeName -eq "numberofemployees" -and $_.Operator -eq [Microsoft.Xrm.Sdk.Query.ConditionOperator]::GreaterEqual -and [int]$_.Values[0] -eq 20 }).Count -eq 1;
    };
    Assert-Test "Order converted (name descending)" { $query.Orders.Count -eq 1 -and $query.Orders[0].AttributeName -eq "name" -and $query.Orders[0].OrderType -eq [Microsoft.Xrm.Sdk.Query.OrderType]::Descending };

    $rows = Get-XrmMultipleRecords -XrmClient $Global:XrmClient -Query $query -AsArray;
    Assert-Test "Converted query run: the two matching accounts, in the order of the fetch ($(@($rows | ForEach-Object { $_.name }) -join ', '))" {
        $rows.Count -eq 2 -and $rows[0].name -eq "$prefix-3" -and $rows[1].name -eq "$prefix-2";
    };

    $extended = $query | Add-XrmQueryCondition -Field "numberofemployees" -Condition LessThan -Values 30;
    $extendedRows = Get-XrmMultipleRecords -XrmClient $Global:XrmClient -Query $extended -AsArray;
    Assert-Test "Converted query extended with Add-XrmQueryCondition" { $extendedRows.Count -eq 1 -and $extendedRows[0].name -eq "$prefix-2" };

    $badFetchError = $null;
    try { Get-XrmQueryFromFetch -XrmClient $Global:XrmClient -FetchXml "<fetch><entity name='account'><attribute name='name' /></fetch>" -ErrorAction Stop | Out-Null; } catch { $badFetchError = $_.Exception.Message; }
    Assert-Test "FetchXml not well formed: error raised ($badFetchError)" { $null -ne $badFetchError };

    # Without a try block on the stack, the failed request is a statement-terminating error and the function goes on (conventions.md, rule 5):
    # the response must not be read then. A runspace of its own, on the same client.
    $runspace = [runspacefactory]::CreateRunspace();
    $runspace.Open();
    $shell = [powershell]::Create();
    $shell.Runspace = $runspace;
    try {
        $modulePath = (Resolve-Path "$PSScriptRoot\..\..\PowerDataOps.psd1").Path;
        $null = $shell.AddScript({
                param($ModulePath, $Client)
                $env:PDO_LOG_RETENTION_DAYS = "0";
                Import-Module $ModulePath -DisableNameChecking 6>$null 3>$null | Out-Null;
                $result = Get-XrmQueryFromFetch -XrmClient $Client -FetchXml "<fetch><entity name='account'><attribute name='name' /></fetch>";
                "PDO-RESULT:$($null -eq $result)";
            }).AddArgument($modulePath).AddArgument($Global:XrmClient);
        $runspaceOutput = @($shell.Invoke());
        $runspaceErrors = @($shell.Streams.Error | ForEach-Object { $_.Exception.Message });
    }
    finally {
        $shell.Dispose();
        $runspace.Dispose();
    }
    Write-Host "    Errors: $($runspaceErrors -join ' | ')" -ForegroundColor DarkGray;
    Assert-Test "Failed conversion without try block: nothing returned" { @($runspaceOutput | Where-Object { "$_" -eq "PDO-RESULT:True" }).Count -eq 1 };
    Assert-Test "Failed conversion without try block: the request error only, no 'Cannot index into a null array' ($($runspaceErrors.Count) error(s))" {
        $runspaceErrors.Count -eq 1 -and @($runspaceErrors | Where-Object { $_ -like "*null array*" }).Count -eq 0;
    };

    # ============================================================
    Write-Section "Get-XrmRecordsFromView";
    # ============================================================
    $viewName = Get-TestName -Prefix "FetchViewView";
    $viewFetchXml = "<fetch><entity name='account'><attribute name='name' /><attribute name='accountid' /><filter><condition attribute='name' operator='like' value='$prefix-%' /></filter><order attribute='name' /></entity></fetch>";
    $layoutXml = "<grid name='resultset' object='1' jump='name' select='1' icon='1' preview='1'><row name='result' id='accountid'><cell name='name' width='300' /></row></grid>";
    $viewRef = $Global:XrmClient | Add-XrmView -EntityLogicalName "account" -Name $viewName -FetchXml $viewFetchXml -LayoutXml $layoutXml;
    if ($viewRef) { $viewIds.Add($viewRef.Id); }
    Assert-Test "Test view created" { $null -ne $viewRef };

    $viewRows = @(Get-XrmRecordsFromView -XrmClient $Global:XrmClient -EntityLogicalName "account" -ViewName $viewName);
    Assert-Test "Rows of the view query, in its order ($(@($viewRows | ForEach-Object { $_.name }) -join ', '))" {
        $viewRows.Count -eq 3 -and $viewRows[0].name -eq "$prefix-1" -and $viewRows[2].name -eq "$prefix-3" -and $viewRows[0].Id -eq $accountIds[0];
    };

    $pipelineRows = @($Global:XrmClient | Get-XrmRecordsFromView -EntityLogicalName "account" -ViewName $viewName);
    Assert-Test "Client from the pipeline: same rows" { $pipelineRows.Count -eq 3 };

    $unknownViewName = Get-TestName -Prefix "NoView";
    $unknownViewError = $null;
    try { Get-XrmRecordsFromView -XrmClient $Global:XrmClient -EntityLogicalName "account" -ViewName $unknownViewName -ErrorAction Stop | Out-Null; } catch { $unknownViewError = $_.Exception.Message; }
    Assert-Test "Unknown view: error naming the view and the table ($unknownViewError)" { $unknownViewError -eq "View '$unknownViewName' not found on table 'account'." };

    # Two views of the same name gave an array of FetchXml, hence an invalid query (B7)
    $twinRef = $Global:XrmClient | Add-XrmView -EntityLogicalName "account" -Name $viewName -FetchXml $viewFetchXml -LayoutXml $layoutXml;
    if ($twinRef) { $viewIds.Add($twinRef.Id); }
    $twinError = $null;
    try { Get-XrmRecordsFromView -XrmClient $Global:XrmClient -EntityLogicalName "account" -ViewName $viewName -ErrorAction Stop | Out-Null; } catch { $twinError = $_.Exception.Message; }
    Assert-Test "Two views of the same name: error naming both ($twinError)" { $twinError -like "Several views of table 'account' are named '$viewName'*" -and $twinError -like "*$($viewRef.Id)*" -and $twinError -like "*$($twinRef.Id)*" };
}
finally {
    # ============================================================
    Write-Section "Cleanup";
    # ============================================================
    foreach ($viewId in $viewIds) {
        try { $Global:XrmClient | Remove-XrmRecord -LogicalName "savedquery" -Id $viewId; } catch { Write-Host "  View $viewId not deleted: $($_.Exception.Message)" -ForegroundColor Red; }
    }
    foreach ($accountId in $accountIds) {
        try { $Global:XrmClient | Remove-XrmRecord -LogicalName "account" -Id $accountId; } catch { Write-Host "  Account $accountId not deleted: $($_.Exception.Message)" -ForegroundColor Red; }
    }
}
Assert-Test "Test views and accounts deleted" {
    @($viewIds | Where-Object { $null -ne (Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName "savedquery" -Id $_ -Columns "name" -IfExists) }).Count -eq 0 -and
    @($accountIds | Where-Object { $null -ne (Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName "account" -Id $_ -Columns "name" -IfExists) }).Count -eq 0;
};

Write-TestSummary;
