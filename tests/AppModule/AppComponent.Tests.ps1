<#!
    Integration Test: AppComponent cmdlets
    Validates add / get / remove app module components, before publishing (Get-XrmAppComponents -Unpublished) and after.
    Cmdlets: Add-XrmAppComponents, Remove-XrmAppComponents, Add-XrmAppComponent, Remove-XrmAppComponent (one component), Get-XrmAppComponents.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$suffix = Get-Random -Minimum 10000 -Maximum 99999;

Write-Section "Create App Module and SiteMap";
$iconQuery = New-XrmQueryExpression -LogicalName "webresource" -Columns "name" -TopCount 1;
$iconQuery = $iconQuery | Add-XrmQueryCondition -Field "webresourcetype" -Condition Equal -Values 11;
$icon = $Global:XrmClient | Get-XrmMultipleRecords -Query $iconQuery | Select-Object -First 1;
$defaultSolution = $Global:XrmClient | Get-XrmSolution -SolutionUniqueName "Default" -Columns "publisherid";

$appRef = $Global:XrmClient | Add-XrmAppModule -Name "PDO App Components $suffix" -UniqueName "pdoappcomp$suffix" -WebResourceId $icon.Id -PublisherReference $defaultSolution.publisherid_Value;
Assert-Test "AppModule created" { $null -ne $appRef -and $appRef.Id -ne [Guid]::Empty };

$siteMapRef = $Global:XrmClient | Add-XrmSiteMap -Name "PDO App Components $suffix" -SiteMapXml '<SiteMap><Area Id="A1"><Group Id="G1"><SubArea Id="S1" Entity="account" /></Group></Area></SiteMap>';
Assert-Test "SiteMap created" { $null -ne $siteMapRef };

$view = @($Global:XrmClient | Get-XrmViews -EntityLogicalName "account" -Columns "name")[0];

# EntityReference and hashtable descriptors (H16)
Write-Section "Add components to the unpublished app";
$components = @(
    (New-XrmEntityReference -LogicalName "sitemap" -Id $siteMapRef.Id),
    @{ ComponentId = $view.Id; ComponentEntityLogicalName = "savedquery" }
);
$Global:XrmClient | Add-XrmAppComponents -AppModuleId $appRef.Id -Components $components | Out-Null;

$unpublishedComponents = $Global:XrmClient | Get-XrmAppComponents -AppModuleId $appRef.Id -Unpublished;
$unpublishedTypes = @($unpublishedComponents.Entities | ForEach-Object { $_["componenttype"].Value });
Assert-Test "-Unpublished returns an EntityCollection" { $unpublishedComponents -is [Microsoft.Xrm.Sdk.EntityCollection] };
Assert-Test "-Unpublished returns the sitemap (62) and the view (26) before publishing" {
    $unpublishedTypes -contains 62 -and $unpublishedTypes -contains 26;
};

$publishedError = $null;
try {
    $Global:XrmClient | Get-XrmAppComponents -AppModuleId $appRef.Id -ErrorAction Stop | Out-Null;
}
catch {
    $publishedError = $_.Exception.Message;
}
Assert-Test "Without -Unpublished, RetrieveAppComponents fails on a never published app" { $null -ne $publishedError };

Write-Section "Publish";
$Global:XrmClient | Publish-XrmComponent -ComponentName "appmodule" -ComponentId $appRef.Id | Out-Null;
$publishedComponents = $Global:XrmClient | Get-XrmAppComponents -AppModuleId $appRef.Id;
$publishedTypes = @($publishedComponents.Entities | ForEach-Object { $_["componenttype"].Value });
Assert-Test "After publish, RetrieveAppComponents returns the sitemap and the view" {
    $publishedTypes -contains 62 -and $publishedTypes -contains 26;
};

Write-Section "Remove Component";
$Global:XrmClient | Remove-XrmAppComponents -AppModuleId $appRef.Id -Components @(@{ ComponentId = $view.Id; ComponentEntityLogicalName = "savedquery" }) | Out-Null;
$afterRemove = $Global:XrmClient | Get-XrmAppComponents -AppModuleId $appRef.Id -Unpublished;
$afterRemoveTypes = @($afterRemove.Entities | ForEach-Object { $_["componenttype"].Value });
Assert-Test "Component removed (view gone, sitemap kept)" {
    $afterRemoveTypes -notcontains 26 -and $afterRemoveTypes -contains 62;
};

Write-Section "Add-XrmAppComponent / Remove-XrmAppComponent (one component)";
$mainForm = @(Get-XrmForms -XrmClient $Global:XrmClient -EntityLogicalName "account" -FormType 2 -Columns "name")[0];
$addOneResponse = $Global:XrmClient | Add-XrmAppComponent -AppModuleId $appRef.Id -ComponentId $mainForm.Id -ComponentEntityLogicalName "systemform";
$afterAddOne = $Global:XrmClient | Get-XrmAppComponents -AppModuleId $appRef.Id -Unpublished;
$formRowsAfterAdd = @($afterAddOne.Entities | Where-Object { $_["componenttype"].Value -eq 60 -and $_["objectid"] -eq $mainForm.Id });
$afterAddOneTypes = @($afterAddOne.Entities | ForEach-Object { $_["componenttype"].Value });
Assert-Test "Add-XrmAppComponent - returns the AddAppComponents response" { $addOneResponse -is [Microsoft.Xrm.Sdk.OrganizationResponse] -and $addOneResponse.ResponseName -eq "AddAppComponents" };
Assert-Test "Add-XrmAppComponent - account main form '$($mainForm.name)' (60) in the app, sitemap kept" { $formRowsAfterAdd.Count -eq 1 -and $afterAddOneTypes -contains 62 };

$removeOneResponse = $Global:XrmClient | Remove-XrmAppComponent -AppModuleId $appRef.Id -ComponentId $mainForm.Id -ComponentEntityLogicalName "systemform";
$afterRemoveOne = $Global:XrmClient | Get-XrmAppComponents -AppModuleId $appRef.Id -Unpublished;
$formRowsAfterRemove = @($afterRemoveOne.Entities | Where-Object { $_["componenttype"].Value -eq 60 -and $_["objectid"] -eq $mainForm.Id });
$afterRemoveOneTypes = @($afterRemoveOne.Entities | ForEach-Object { $_["componenttype"].Value });
Assert-Test "Remove-XrmAppComponent - returns the RemoveAppComponents response" { $removeOneResponse -is [Microsoft.Xrm.Sdk.OrganizationResponse] -and $removeOneResponse.ResponseName -eq "RemoveAppComponents" };
Assert-Test "Remove-XrmAppComponent - form gone, sitemap kept" { $formRowsAfterRemove.Count -eq 0 -and $afterRemoveOneTypes -contains 62 };

Write-Section "Cleanup";
# Publishing added Dataverse search rows (dvtablesearch) for the app, one of which blocks a plain delete: Remove-XrmAppModule deletes them first
$searchQuery = New-XrmQueryExpression -LogicalName "dvtablesearch" -Columns "name";
$searchQuery.Criteria.FilterOperator = [Microsoft.Xrm.Sdk.Query.LogicalOperator]::Or;
$searchQuery = $searchQuery | Add-XrmQueryCondition -Field "m365appmoduleid" -Condition Equal -Values $appRef.Id;
$searchQuery = $searchQuery | Add-XrmQueryCondition -Field "appmoduleid" -Condition Equal -Values $appRef.Id;
# The published app's rows are written after PublishXml returns, one after the other: Remove-XrmAppModule retries when one added
# since its query blocks the deletion. Here the rows seen are only printed (the deletion is not delayed, so the retry is exercised)
$searchRows = Get-XrmMultipleRecords -XrmClient $Global:XrmClient -Query $searchQuery -AsArray;
Write-Host "  dvtablesearch rows of the app before the deletion: $(($searchRows | ForEach-Object { $_.name }) -join ', ')" -ForegroundColor DarkGray;
$cleanupErrors = [System.Collections.Generic.List[string]]::new();
try {
    $retries = @($Global:XrmClient | Remove-XrmAppModule -AppModuleReference $appRef -ErrorAction Stop -Verbose 4>&1 | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] -and $_.Message -like "App deletion blocked*" });
    Write-Host "  Remove-XrmAppModule retries: $($retries.Count)$(if ($retries) { " ($($retries[0].Message))" })" -ForegroundColor DarkGray;
}
catch { $cleanupErrors.Add("app: $($_.Exception.Message)"); }
try { $Global:XrmClient | Remove-XrmRecord -LogicalName "sitemap" -Id $siteMapRef.Id -ErrorAction Stop; } catch { $cleanupErrors.Add("sitemap: $($_.Exception.Message)"); }
Assert-Test "Cleanup complete (app and sitemap deleted) $($cleanupErrors -join ' | ')" {
    $cleanupErrors.Count -eq 0 -and @(Get-XrmAppModules -XrmClient $Global:XrmClient -Id $appRef.Id -Unpublished -Columns "name").Count -eq 0;
};
# A row still written by the publish after the deletion would stay orphaned: read again 30 s later
$leftNames = @();
for ($attempt = 0; $attempt -lt 4; $attempt++) {
    # -AsArray returns one object, the array: assign it before reading it
    $leftRows = Get-XrmMultipleRecords -XrmClient $Global:XrmClient -Query $searchQuery -AsArray;
    $leftNames += @($leftRows | ForEach-Object { $_.name });
    if ($attempt -lt 3) { Start-Sleep -Seconds 10; }
}
Assert-Test "Remove-XrmAppModule deleted the dvtablesearch rows of the app, none written after ($(($leftNames | Sort-Object -Unique) -join ', '))" { $leftNames.Count -eq 0 };
$leftRows = Get-XrmMultipleRecords -XrmClient $Global:XrmClient -Query $searchQuery -AsArray;
foreach ($leftRow in $leftRows) { Remove-XrmRecord -XrmClient $Global:XrmClient -LogicalName "dvtablesearch" -Id $leftRow.Id -IfExists; }
Write-TestSummary;
