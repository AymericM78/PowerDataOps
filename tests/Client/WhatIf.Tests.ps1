<#
    Integration Test: -WhatIf (brief lot 3c, E07)
    Writes asked with -WhatIf change nothing, directly, nested (Set-XrmRecordState => Update-XrmRecord => Invoke-XrmRequest)
    or in batches; reads still run.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$prefix = Get-TestName -Prefix "WhatIf";

Write-Section "Setup";
$accountId = $Global:XrmClient | Add-XrmRecord -Record (New-XrmEntity -LogicalName "account" -Attributes @{ name = "$prefix-real"; description = "original" });
Assert-Test "Real account created" { $accountId -ne [Guid]::Empty };
$accountRef = New-XrmEntityReference -LogicalName "account" -Id $accountId;

function Get-Description { ($Global:XrmClient | Get-XrmRecord -LogicalName "account" -Id $accountId -Columns "description").description }

Write-Section "Direct writes";
$whatIfId = $Global:XrmClient | Add-XrmRecord -Record (New-XrmEntity -LogicalName "account" -Attributes @{ name = "$prefix-whatif" }) -WhatIf -ErrorVariable addErrors;
$whatIfRow = $Global:XrmClient | Get-XrmRecord -LogicalName "account" -AttributeName "name" -Value "$prefix-whatif";
Assert-Test "Add-XrmRecord -WhatIf: nothing created, nothing returned, no error" { $null -eq $whatIfId -and $null -eq $whatIfRow -and $addErrors.Count -eq 0 };

$copiedForm = $Global:XrmClient | Copy-XrmForm -SourceFormId ([Guid]::NewGuid()) -NewName "$prefix-form" -WhatIf -ErrorVariable copyErrors;
Assert-Test "Copy-XrmForm -WhatIf: nothing returned, no error" { $null -eq $copiedForm -and $copyErrors.Count -eq 0 };

$Global:XrmClient | Update-XrmRecord -Record (New-XrmEntity -LogicalName "account" -Id $accountId -Attributes @{ description = "changed" }) -WhatIf;
Assert-Test "Update-XrmRecord -WhatIf: unchanged" { (Get-Description) -eq "original" };

$Global:XrmClient | Remove-XrmRecord -LogicalName "account" -Id $accountId -WhatIf;
Assert-Test "Remove-XrmRecord -WhatIf: still there" { $null -ne ($Global:XrmClient | Get-XrmRecord -LogicalName "account" -Id $accountId -IfExists) };

Write-Section "Nested and batch writes";
$Global:XrmClient | Set-XrmRecordState -RecordReference $accountRef -StateCode 1 -StatusCode 2 -WhatIf | Out-Null;
$state = $Global:XrmClient | Get-XrmRecord -LogicalName "account" -Id $accountId -Columns "statecode";
Assert-Test "Set-XrmRecordState -WhatIf (nested Update-XrmRecord): still active" { ($state | Get-XrmRowValue -Name "statecode" -Raw) -eq 0 };

$records = @(New-XrmEntity -LogicalName "account" -Id $accountId -Attributes @{ description = "batch" });
Update-XrmRecords -XrmClient $Global:XrmClient -Records $records -Quiet -WhatIf | Out-Null;
Assert-Test "Update-XrmRecords -WhatIf (sequential batch): unchanged" { (Get-Description) -eq "original" };

Update-XrmRecords -XrmClient $Global:XrmClient -Records $records -Parallel -ThreadCount 2 -Quiet -WhatIf | Out-Null;
Assert-Test "Update-XrmRecords -Parallel -WhatIf: unchanged" { (Get-Description) -eq "original" };

$deleteQuery = New-XrmQueryExpression -LogicalName "account" | Add-XrmQueryCondition -Field "name" -Condition BeginsWith -Values $prefix;
$bulkStatus = $Global:XrmClient | Add-XrmBulkDelete -Query $deleteQuery -JobName "PowerDataOps test $prefix" -Wait -WhatIf;
Assert-Test "Add-XrmBulkDelete -Wait -WhatIf: no job, no error, account still there" { $null -eq $bulkStatus -and $null -ne ($Global:XrmClient | Get-XrmRecord -LogicalName "account" -Id $accountId -IfExists) };

Write-Section "Create cmdlets under -WhatIf: nothing returned, no error";
$defaultPublisher = (Get-XrmSolution -XrmClient $Global:XrmClient -SolutionUniqueName "Default" -Columns "publisherid").publisherid_Value;
$iconId = @(Get-XrmMultipleRecords -XrmClient $Global:XrmClient -Query (New-XrmQueryExpression -LogicalName "webresource" -Columns "name" -TopCount 1 | Add-XrmQueryCondition -Field "webresourcetype" -Condition Equal -Values 11))[0].Id;
$webResourceFolder = Join-Path ([System.IO.Path]::GetTempPath()) "pdo-whatif-$([Guid]::NewGuid().ToString('N').Substring(0, 8))";
New-Item -ItemType Directory -Path (Join-Path $webResourceFolder "new_") -Force | Out-Null;
Set-Content -Path (Join-Path $webResourceFolder "new_\pdowhatif.js") -Value "// what if";
$createCalls = [ordered]@{
    "Add-XrmSecurityRole"    = { Add-XrmSecurityRole -XrmClient $Global:XrmClient -Name "$prefix-role" -WhatIf -ErrorAction Stop };
    "Add-XrmConnectionRole"  = { Add-XrmConnectionRole -XrmClient $Global:XrmClient -Name "$prefix-connectionrole" -WhatIf -ErrorAction Stop };
    "Add-XrmSiteMap"         = { Add-XrmSiteMap -XrmClient $Global:XrmClient -Name "$prefix-sitemap" -SiteMapXml "<SiteMap />" -WhatIf -ErrorAction Stop };
    "Add-XrmAppModule"       = { Add-XrmAppModule -XrmClient $Global:XrmClient -Name "$prefix-app" -UniqueName "pdowhatifapp" -WebResourceId $iconId -WhatIf -ErrorAction Stop };
    "Add-XrmPublisher"       = { Add-XrmPublisher -XrmClient $Global:XrmClient -UniqueName "pdowhatifpub" -DisplayName "$prefix" -Prefix "pdw" -OptionValuePrefix 12345 -WhatIf -ErrorAction Stop };
    "Add-XrmSolution"        = { Add-XrmSolution -XrmClient $Global:XrmClient -UniqueName "pdowhatifsol" -DisplayName "$prefix" -PublisherReference $defaultPublisher -WhatIf -ErrorAction Stop };
    "Upsert-XrmWebResource"  = { Upsert-XrmWebResource -XrmClient $Global:XrmClient -FilePath (Join-Path $webResourceFolder "new_\pdowhatif.js") -SolutionUniqueName "Default" -Prefix "new_" -WhatIf -ErrorAction Stop };
    # Batch 17: they returned a reference (and went on with translations and solution) after a skipped upsert
    "Upsert-XrmChart"        = { Upsert-XrmChart -XrmClient $Global:XrmClient -Id ([Guid]::NewGuid()) -EntityLogicalName "account" -Labels @{ 1033 = "$prefix-chart"; 1036 = "$prefix-graphique" } -DataDescription "<datadefinition />" -PresentationDescription "<Chart />" -SolutionUniqueName "Default" -WhatIf -ErrorAction Stop };
    "Upsert-XrmForm"         = { Upsert-XrmForm -XrmClient $Global:XrmClient -Id ([Guid]::NewGuid()) -EntityLogicalName "account" -Name "$prefix-form" -FormXml "<form />" -FormType 2 -SolutionUniqueName "Default" -WhatIf -ErrorAction Stop };
    "Upsert-XrmSiteMap"      = { Upsert-XrmSiteMap -XrmClient $Global:XrmClient -Id ([Guid]::NewGuid()) -Name "$prefix-upsertsitemap" -SiteMapXml "<SiteMap />" -SolutionUniqueName "Default" -WhatIf -ErrorAction Stop };
    # Batch 19 (S5): the creation path of a business process flow (a real one creates its own table)
    "Upsert-XrmBusinessProcessFlow" = { Upsert-XrmBusinessProcessFlow -XrmClient $Global:XrmClient -Id ([Guid]::NewGuid()) -UniqueName "new_pdowhatifbpf" -PrimaryEntity "contact" -Labels @{ 1033 = "$prefix-bpf"; 1036 = "$prefix-processus" } -LanguageCode 1036 -Xaml "<Activity />" -SolutionUniqueName "Default" -WhatIf -ErrorAction Stop };
};
foreach ($cmdletName in $createCalls.Keys) {
    $callError = $null;
    $callOutput = $null;
    try { $callOutput = & $createCalls[$cmdletName]; } catch { $callError = $_.Exception.Message; }
    Assert-Test "$cmdletName -WhatIf: nothing returned, no error $callError" { $null -eq $callError -and $null -eq $callOutput };
}
Remove-Item -Path $webResourceFolder -Recurse -Force -ErrorAction SilentlyContinue;
Assert-Test "Nothing created by the -WhatIf calls" {
    $null -eq ($Global:XrmClient | Get-XrmRecord -LogicalName "role" -AttributeName "name" -Value "$prefix-role") -and
    $null -eq ($Global:XrmClient | Get-XrmRecord -LogicalName "webresource" -AttributeName "name" -Value "new_/pdowhatif.js");
};

Write-Section "Other writes under -WhatIf: nothing returned, no error (M9, M10, M11, M12, B15, B39, B42)";
$userId = ($Global:XrmClient | Invoke-XrmRequest -Request (New-XrmRequest -Name "WhoAmI")).Results["UserId"];
$userReference = New-XrmEntityReference -LogicalName "systemuser" -Id $userId;
$roles = Get-XrmMultipleRecords -XrmClient $Global:XrmClient -Query (New-XrmQueryExpression -LogicalName "role" -Columns "name" -TopCount 1) -AsArray;
$svgIconName = ($Global:XrmClient | Get-XrmRecord -LogicalName "webresource" -Id $iconId -Columns "name").name;
$themes = Get-XrmMultipleRecords -XrmClient $Global:XrmClient -Query (New-XrmQueryExpression -LogicalName "theme" -Columns "name" -TopCount 1) -AsArray;
$scratchFolder = Join-Path ([System.IO.Path]::GetTempPath()) "pdo-whatif-$([Guid]::NewGuid().ToString('N').Substring(0, 8))";
New-Item -ItemType Directory -Path $scratchFolder -Force | Out-Null;
$uploadFilePath = Join-Path $scratchFolder "upload.txt";
Set-Content -Path $uploadFilePath -Value "what if";
$wordFilePath = Join-Path $scratchFolder "document.docx";
$layoutXml = "<grid name='resultset' object='1' jump='name' select='1' icon='1' preview='1'><row name='result' id='accountid'><cell name='name' width='300' /></row></grid>";
$otherCalls = [ordered]@{
    "Add-XrmChart"               = { Add-XrmChart -XrmClient $Global:XrmClient -EntityLogicalName "account" -Name "$prefix-chart" -DataDescription "<datadefinition />" -PresentationDescription "<Chart />" -WhatIf -ErrorAction Stop };
    "Add-XrmForm"                = { Add-XrmForm -XrmClient $Global:XrmClient -EntityLogicalName "account" -Name "$prefix-form" -FormXml "<form />" -FormType 2 -WhatIf -ErrorAction Stop };
    "Add-XrmDashboard"           = { Add-XrmDashboard -XrmClient $Global:XrmClient -Name "$prefix-dashboard" -FormXml "<form />" -WhatIf -ErrorAction Stop };
    "Add-XrmView"                = { Add-XrmView -XrmClient $Global:XrmClient -EntityLogicalName "account" -Name "$prefix-view" -FetchXml "<fetch><entity name='account'><attribute name='name' /></entity></fetch>" -LayoutXml $layoutXml -WhatIf -ErrorAction Stop };
    "Copy-XrmSecurityRole"       = { Copy-XrmSecurityRole -XrmClient $Global:XrmClient -SourceRoleReference $roles[0].Reference -Name "$prefix-rolecopy" -WhatIf -ErrorAction Stop };
    "New-XrmEmail"               = { New-XrmEmail -XrmClient $Global:XrmClient -From @(New-XrmActivityParty -PartyReference $userReference) -To @(New-XrmActivityParty -PartyReference $userReference) -Subject "$prefix-email" -WhatIf -ErrorAction Stop };
    "Update-XrmRollupField"      = { Update-XrmRollupField -XrmClient $Global:XrmClient -RecordReference $accountRef -FieldName "openrevenue" -WhatIf -ErrorAction Stop };
    "Set-XrmTableIcon"           = { Set-XrmTableIcon -XrmClient $Global:XrmClient -EntityLogicalName "account" -WebResourceName $svgIconName -WhatIf -ErrorAction Stop };
    "Import-XrmRibbon"           = { Import-XrmRibbon -XrmClient $Global:XrmClient -EntityLogicalName "account" -RibbonDiffXml "<RibbonDiffXml />" -WhatIf -ErrorAction Stop };
    "Export-XrmRecordToWord"     = { Export-XrmRecordToWord -XrmClient $Global:XrmClient -RecordReference $accountRef -TemplateReference (New-XrmEntityReference -LogicalName "documenttemplate" -Id ([Guid]::NewGuid())) -OutputPath $wordFilePath -WhatIf -ErrorAction Stop };
    "Update-XrmOptionSetColors"  = { Update-XrmOptionSetColors -XrmClient $Global:XrmClient -EntityLogicalName "account" -AttributeLogicalName "industrycode" -Colors @{ 1 = "#FF0000" } -WhatIf -ErrorAction Stop };
    "Update-XrmRecordFileUpload" = { Update-XrmRecordFileUpload -XrmClient $Global:XrmClient -Record (New-XrmEntity -LogicalName "account" -Id $accountId -Attributes @{}) -FileAttributeLogicalName "pdo_file" -FilePath $uploadFilePath -WhatIf -ErrorAction Stop };
    "Publish-XrmTheme"           = { Publish-XrmTheme -XrmClient $Global:XrmClient -Name $themes[0].name -WhatIf -ErrorAction Stop };
};
foreach ($cmdletName in $otherCalls.Keys) {
    $callError = $null;
    $callOutput = $null;
    try { $callOutput = & $otherCalls[$cmdletName] 2>&1; } catch { $callError = $_.Exception.Message; }
    Assert-Test "$cmdletName -WhatIf: nothing returned, no error $callError" { $null -eq $callError -and $null -eq $callOutput };
}
Assert-Test "Export-XrmRecordToWord -WhatIf: no file written" { -not (Test-Path $wordFilePath) };
$createdByOtherCalls = @(
    ($Global:XrmClient | Get-XrmRecord -LogicalName "savedqueryvisualization" -AttributeName "name" -Value "$prefix-chart"),
    ($Global:XrmClient | Get-XrmRecord -LogicalName "systemform" -AttributeName "name" -Value "$prefix-form"),
    ($Global:XrmClient | Get-XrmRecord -LogicalName "systemform" -AttributeName "name" -Value "$prefix-dashboard"),
    ($Global:XrmClient | Get-XrmRecord -LogicalName "savedquery" -AttributeName "name" -Value "$prefix-view"),
    ($Global:XrmClient | Get-XrmRecord -LogicalName "role" -AttributeName "name" -Value "$prefix-rolecopy"),
    ($Global:XrmClient | Get-XrmRecord -LogicalName "email" -AttributeName "subject" -Value "$prefix-email")
) | Where-Object { $null -ne $_ };
Assert-Test "Nothing created by these -WhatIf calls" { $createdByOtherCalls.Count -eq 0 };
Remove-Item -Path $scratchFolder -Recurse -Force -ErrorAction SilentlyContinue;

Write-Section "Themes: unknown theme (B39)";
foreach ($themeCall in @(
        @{ Name = "Publish-XrmTheme"; Call = { Publish-XrmTheme -XrmClient $Global:XrmClient -Name "$prefix-theme" -ErrorAction Stop } },
        @{ Name = "Set-XrmThemeColor"; Call = { Set-XrmThemeColor -XrmClient $Global:XrmClient -Name "$prefix-theme" -LabelAndLinkColor "#000000" -BackgroundColor "#FFFFFF" -ErrorAction Stop } }
    )) {
    $themeError = $null;
    try { & $themeCall.Call | Out-Null; } catch { $themeError = $_.Exception.Message; }
    Assert-Test "$($themeCall.Name) on an unknown theme: 'Theme ... not found' ($themeError)" { $themeError -eq "Theme '$prefix-theme' not found." };
}

Write-Section "Reads still run under -WhatIf";
$read = $Global:XrmClient | Invoke-XrmRequest -Request (New-XrmRequest -Name "WhoAmI") -WhatIf;
Assert-Test "Invoke-XrmRequest -WhatIf on a read request: executed" { $null -ne $read -and $read.Results["UserId"] -ne [Guid]::Empty };

Write-Section "Without -WhatIf";
$Global:XrmClient | Update-XrmRecord -Record (New-XrmEntity -LogicalName "account" -Id $accountId -Attributes @{ description = "changed" });
Assert-Test "Update-XrmRecord without -WhatIf: applied (no prompt with the default ConfirmPreference)" { (Get-Description) -eq "changed" };

Write-Section "Cleanup";
$Global:XrmClient | Remove-XrmRecord -LogicalName "account" -Id $accountId;
Assert-Test "Cleanup complete" { $null -eq ($Global:XrmClient | Get-XrmRecord -LogicalName "account" -Id $accountId -IfExists) };

Write-TestSummary;
