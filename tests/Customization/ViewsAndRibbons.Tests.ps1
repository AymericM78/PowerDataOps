<#
    Integration Test: views and ribbons (brief lot 6: A07, A08)
    Get-XrmViews -QueryType -IsDefault, Upsert-XrmView -IsDefault, Get-XrmRibbon (several tables), Export-XrmRibbon, Import-XrmRibbon -TargetSolutionUniqueName [-DoNotIncludeSubcomponents] (K08).
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$suffix = Get-Random -Minimum 10000 -Maximum 99999;
$tableName = "new_pdoview$suffix";
$Global:XrmClient | Add-XrmTable -LogicalName $tableName -DisplayName "PDO view $suffix" -PluralName "PDO views" -PrimaryAttributeSchemaName "new_name" -PrimaryAttributeDisplayName "Name" | Out-Null;

# ============================================================
# Views
# ============================================================
Write-Section "Get-XrmViews -QueryType -IsDefault";

$defaultViews = @(Get-XrmViews -XrmClient $Global:XrmClient -EntityLogicalName $tableName -QueryType 0 -IsDefault -Columns "name", "querytype", "isdefault");
Assert-Test "One default public view on a new table" { $defaultViews.Count -eq 1 -and ($defaultViews[0] | Get-XrmRowValue -Name "isdefault") };
$quickFind = @(Get-XrmViews -XrmClient $Global:XrmClient -EntityLogicalName $tableName -QueryType 4 -Columns "name", "querytype");
Assert-Test "-QueryType 4: the quick find view" { $quickFind.Count -eq 1 -and ($quickFind[0] | Get-XrmRowValue -Name "querytype") -eq 4 };
$publicViews = @(Get-XrmViews -XrmClient $Global:XrmClient -EntityLogicalName $tableName -QueryType 0 -Columns "name");

Write-Section "Upsert-XrmView -IsDefault";
$viewId = [Guid]::NewGuid();
$fetchXml = "<fetch><entity name='$tableName'><attribute name='new_name' /></entity></fetch>";
$layoutXml = "<grid name='resultset' object='1' jump='new_name' select='1' icon='1' preview='1'><row name='result' id='${tableName}id'><cell name='new_name' width='300' /></row></grid>";
Upsert-XrmView -XrmClient $Global:XrmClient -Id $viewId -EntityLogicalName $tableName -Name "PDO default $suffix" -FetchXml $fetchXml -LayoutXml $layoutXml -IsDefault $true | Out-Null;
$defaultViews = @(Get-XrmViews -XrmClient $Global:XrmClient -EntityLogicalName $tableName -QueryType 0 -IsDefault -Columns "name");
Assert-Test "The new view is the only default public view ($($defaultViews.Count) default)" { $defaultViews.Count -eq 1 -and $defaultViews[0].Id -eq $viewId };
Assert-Test "One more public view" { @(Get-XrmViews -XrmClient $Global:XrmClient -EntityLogicalName $tableName -QueryType 0 -Columns "name").Count -eq $publicViews.Count + 1 };

Write-Section "Upsert-XrmView -IsDefault that fails (M13)";
# Column unknown to the table: the platform refuses the view, the current default view must keep its flag
$badFetchXml = "<fetch><entity name='$tableName'><attribute name='new_doesnotexist' /></entity></fetch>";
$failedView = $null;
$failedViewError = $null;
try {
    $failedView = Upsert-XrmView -XrmClient $Global:XrmClient -Id ([Guid]::NewGuid()) -EntityLogicalName $tableName -Name "PDO failed $suffix" -FetchXml $badFetchXml -LayoutXml $layoutXml -IsDefault $true;
}
catch {
    $failedViewError = $_.Exception.Message;
}
Assert-Test "Failed upsert: error raised, nothing returned" { $failedViewError -like "*new_doesnotexist*" -and $null -eq $failedView };
$defaultViews = @(Get-XrmViews -XrmClient $Global:XrmClient -EntityLogicalName $tableName -QueryType 0 -IsDefault -Columns "name");
Assert-Test "The default view is still the previous one ($($defaultViews.Count) default)" { $defaultViews.Count -eq 1 -and $defaultViews[0].Id -eq $viewId };

Write-Section "Get-XrmMultipleComponents -Unpublished reads every page (M20)";
$publishedViewCount = Get-XrmRecordCount -XrmClient $Global:XrmClient -Query (New-XrmQueryExpression -LogicalName "savedquery");
$allViews = @(Get-XrmMultipleComponents -XrmClient $Global:XrmClient -Query (New-XrmQueryExpression -LogicalName "savedquery" -Columns "name") -Unpublished);
$distinctViewCount = @($allViews | ForEach-Object { $_.Id } | Select-Object -Unique).Count;
Assert-Test "Every view, drafts included: at least the published ones, no duplicate ($($allViews.Count) rows, $publishedViewCount published)" { $allViews.Count -ge $publishedViewCount -and $distinctViewCount -eq $allViews.Count };
# Pages of 5 rows: the paging of RetrieveUnpublishedMultiple itself (cookie and page number)
$accountViewQuery = New-XrmQueryExpression -LogicalName "savedquery" -Columns "name" | Add-XrmQueryCondition -Field "returnedtypecode" -Condition Equal -Values "account";
$accountViewCount = Get-XrmRecordCount -XrmClient $Global:XrmClient -Query (New-XrmQueryExpression -LogicalName "savedquery" | Add-XrmQueryCondition -Field "returnedtypecode" -Condition Equal -Values "account");
$smallPages = & (Get-Module PowerDataOps) {
    param($client, $query)
    $rows = [System.Collections.Generic.List[Microsoft.Xrm.Sdk.Entity]]::new();
    $counters = @{ Pages = 0 };
    Invoke-XrmQueryPagesInternal -XrmClient $client -Query $query -PageSize 5 -Unpublished -OnPage { param($page) $counters.Pages++; $rows.AddRange($page.Entities); };
    [PSCustomObject]@{ Rows = $rows.Count; Pages = $counters.Pages; Distinct = @($rows | ForEach-Object { $_.Id } | Select-Object -Unique).Count };
} $Global:XrmClient $accountViewQuery;
Assert-Test "Pages of 5: every account view once ($($smallPages.Rows) rows in $($smallPages.Pages) pages, $accountViewCount published)" {
    $smallPages.Pages -gt 1 -and $smallPages.Rows -ge $accountViewCount -and $smallPages.Distinct -eq $smallPages.Rows;
};

# ============================================================
# Ribbons
# ============================================================
Write-Section "Get-XrmRibbon / Export-XrmRibbon";

# Existing tables only: the export job can miss a table created seconds before ("not found in the MetadataCache")
$ribbons = @(Get-XrmRibbon -XrmClient $Global:XrmClient -EntityLogicalName "account", "contact");
Assert-Test "Two tables, one export: one RibbonDiffXml each" {
    $ribbons.Count -eq 2 -and $ribbons[0].EntityLogicalName -eq "account" -and $ribbons[1].EntityLogicalName -eq "contact" -and
    @($ribbons | Where-Object { $_.RibbonDiffXml -isnot [System.Xml.XmlElement] }).Count -eq 0;
};
$exported = Export-XrmRibbon -XrmClient $Global:XrmClient -EntityLogicalName "contact";
Assert-Test "Export-XrmRibbon (now through Get-XrmRibbon): same XML" { $exported.OuterXml -eq $ribbons[1].RibbonDiffXml.OuterXml };

Write-Section "Import-XrmRibbon -TargetSolutionUniqueName";
$publisherRef = $Global:XrmClient | Add-XrmPublisher -UniqueName "pdoribbon$suffix" -DisplayName "PDO Ribbon $suffix" -Prefix "pdr" -OptionValuePrefix (10000 + ($suffix % 89999)) -Description "Integration test publisher";
$targetName = "pdoribbonsol$suffix";
$targetRef = $Global:XrmClient | Add-XrmSolution -UniqueName $targetName -DisplayName "PDO Ribbon $suffix" -PublisherReference $publisherRef -Version "1.0.0.0";

# rootcomponentbehavior of a table in the target solution: 0 = with its subcomponents, 1 = shell
function Get-TargetRootBehavior([Guid]$MetadataId) {
    $query = New-XrmQueryExpression -LogicalName "solutioncomponent" -Columns "rootcomponentbehavior" |
        Add-XrmQueryCondition -Field "objectid" -Condition Equal -Values $MetadataId |
        Add-XrmQueryCondition -Field "solutionid" -Condition Equal -Values $targetRef.Id;
    $rows = Get-XrmMultipleRecords -XrmClient $Global:XrmClient -Query $query -AsEntity -AsArray;
    if ($rows.Count -eq 0) { return $null; }
    return $rows[0] | Get-XrmRowValue -Name "rootcomponentbehavior" -Raw;
}
# The contact ribbon is imported back unchanged
Import-XrmRibbon -XrmClient $Global:XrmClient -EntityLogicalName "contact" -RibbonDiffXml $ribbons[1].RibbonDiffXml -PublisherUniqueName "pdoribbon$suffix" -TargetSolutionUniqueName $targetName -Publish $false;
$contact = Get-XrmEntityMetadata -XrmClient $Global:XrmClient -LogicalName "contact" -Filter Entity;
Assert-Test "The table (and its ribbon) is in the target solution" { Test-XrmSolutionComponent -XrmClient $Global:XrmClient -SolutionUniqueName $targetName -ComponentId $contact.MetadataId -ComponentType 1 };
$after = @(Get-XrmRibbon -XrmClient $Global:XrmClient -EntityLogicalName "contact");
Assert-Test "Ribbon unchanged after the round trip" { $after[0].RibbonDiffXml.OuterXml -eq $ribbons[1].RibbonDiffXml.OuterXml };
Assert-Test "No temporary ribbon solution left" { @(Get-XrmSolutions -XrmClient $Global:XrmClient -Columns "uniquename" | Where-Object { $_.uniquename -like "Ribbon*_*" }).Count -eq 0 };
Assert-Test "Default: the table is added as a shell (rootcomponentbehavior 1)" { (Get-TargetRootBehavior -MetadataId $contact.MetadataId) -eq 1 };

# K08: -DoNotIncludeSubcomponents $false, for a table that must travel with its subcomponents (the account ribbon is imported back unchanged)
Import-XrmRibbon -XrmClient $Global:XrmClient -EntityLogicalName "account" -RibbonDiffXml $ribbons[0].RibbonDiffXml -PublisherUniqueName "pdoribbon$suffix" -TargetSolutionUniqueName $targetName -DoNotIncludeSubcomponents $false -Publish $false;
$account = Get-XrmEntityMetadata -XrmClient $Global:XrmClient -LogicalName "account" -Filter Entity;
Assert-Test "-DoNotIncludeSubcomponents `$false: the table comes with its subcomponents (rootcomponentbehavior 0)" { (Get-TargetRootBehavior -MetadataId $account.MetadataId) -eq 0 };

# ============================================================
# Cleanup
# ============================================================
Write-Section "Cleanup";
Uninstall-XrmSolution -XrmClient $Global:XrmClient -SolutionUniqueName $targetName -IfExists;
$Global:XrmClient | Remove-XrmRecord -LogicalName "publisher" -Id $publisherRef.Id -IfExists;
$Global:XrmClient | Remove-XrmTable -LogicalName $tableName | Out-Null;
Assert-Test "Test table removed" { -not (Test-XrmTable -XrmClient $Global:XrmClient -LogicalName $tableName) };

Write-TestSummary;
