<#
    Master Test Runner
    Executes all integration test scripts in order.
    Usage: .\Run-AllTests.ps1
#>
param (
    [Parameter(Mandatory = $false)]
    [string[]]
    $Categories = @()
);

$ErrorActionPreference = "Continue";
$testRoot = $PSScriptRoot;

$allTests = @(
    @{ Category = "Types";         File = "Types\TypeHelpers.Tests.ps1" },
    @{ Category = "Converters";    File = "Converters\ConvertTo-XrmType.Tests.ps1" },
    @{ Category = "Utilities";     File = "Utilities\Initialize-XrmPath.Tests.ps1" },
    @{ Category = "Utilities";     File = "Utilities\Collections.Tests.ps1" },
    @{ Category = "Client";        File = "Client\Connection.Tests.ps1" },
    @{ Category = "Client";        File = "Client\ConnectionString.Tests.ps1" },
    @{ Category = "Client";        File = "Client\AccessToken.Tests.ps1" },
    @{ Category = "Client";        File = "Client\WebApiRequest.Tests.ps1" },
    @{ Category = "Client";        File = "Client\ModuleLoad.Tests.ps1" },
    @{ Category = "Client";        File = "Client\CrossPlatform.Tests.ps1" },
    @{ Category = "Client";        File = "Client\Help.Tests.ps1" },
    @{ Category = "Excel";         File = "Excel\Read-XrmExcelSheet.Tests.ps1" },
    @{ Category = "Metadata";      File = "Metadata\Set-XrmTableIcon.Tests.ps1" },
    @{ Category = "Query";         File = "Query\QueryExpression.Tests.ps1" },
    @{ Category = "Query";         File = "Query\QueryLinkColumns.Tests.ps1" },
    @{ Category = "Client";        File = "Client\RecordOperations.Tests.ps1" },
    @{ Category = "Client";        File = "Client\SdkValues.Tests.ps1" },
    @{ Category = "Client";        File = "Client\XrmClientPropagation.Tests.ps1" },
    @{ Category = "Client";        File = "Client\Watch-XrmAsynchOperation.Tests.ps1" },
    @{ Category = "Client";        File = "Client\ReadingRows.Tests.ps1" },
    @{ Category = "Client";        File = "Client\ScriptBlockScope.Tests.ps1" },
    @{ Category = "Client";        File = "Client\RequestOptions.Tests.ps1" },
    @{ Category = "Client";        File = "Client\Timeouts.Tests.ps1" },
    @{ Category = "Client";        File = "Client\ParallelRequests.Tests.ps1" },
    @{ Category = "Client";        File = "Client\ShouldProcess.Tests.ps1" },
    @{ Category = "Client";        File = "Client\WhatIf.Tests.ps1" },
    @{ Category = "Client";        File = "Client\AccountCrud.Tests.ps1" },
    @{ Category = "Client";        File = "Client\Associations.Tests.ps1" },
    @{ Category = "Client";        File = "Client\DocumentTemplateContent.Tests.ps1" },
    @{ Category = "Client";        File = "Client\Export-XrmRecordToWord.Tests.ps1" },
    @{ Category = "Client";        File = "Client\CustomApi.Tests.ps1" },
    @{ Category = "Client";        File = "Client\Merge.Tests.ps1" },
    @{ Category = "Client";        File = "Client\LegacyCommands.Tests.ps1" },
    @{ Category = "Security";      File = "Security\Security.Tests.ps1" },
    @{ Category = "Security";      File = "Security\SecurityRoles.Tests.ps1" },
    @{ Category = "Security";      File = "Security\Privileges.Tests.ps1" },
    @{ Category = "Organization";  File = "Organization\EnvironmentVariables.Tests.ps1" },
    @{ Category = "Organization";  File = "Organization\OrganizationSettings.Tests.ps1" },
    @{ Category = "Email";         File = "Email\Email.Tests.ps1" },
    @{ Category = "Workflows";     File = "Workflows\Workflows.Tests.ps1" },
    @{ Category = "Workflows";     File = "Workflows\ConnectionReferences.Tests.ps1" },
    @{ Category = "Workflows";     File = "Workflows\CloudFlows.Tests.ps1" },
    @{ Category = "Plugins";       File = "Plugins\PluginSteps.Tests.ps1" },
    @{ Category = "Customization"; File = "Customization\Customization.Tests.ps1" },
    @{ Category = "Customization"; File = "Customization\Ribbon.Tests.ps1" },
    @{ Category = "Customization"; File = "Customization\PCF.Tests.ps1" },
    @{ Category = "Customization"; File = "Customization\AddForm.Tests.ps1" },
    @{ Category = "Customization"; File = "Customization\Commands.Tests.ps1" },
    @{ Category = "Metadata";      File = "Metadata\MetadataCrud.Tests.ps1" },
    @{ Category = "Metadata";      File = "Metadata\ColumnTypes.Tests.ps1" },
    @{ Category = "Metadata";      File = "Metadata\OptionSetValues.Tests.ps1" },
    @{ Category = "Metadata";      File = "Metadata\MetadataSettings.Tests.ps1" },
    @{ Category = "Metadata";      File = "Metadata\MultilingualLabels.Tests.ps1" },
    @{ Category = "Metadata";      File = "Metadata\LocalizedLabel.Tests.ps1" },
    @{ Category = "Solutions";     File = "Solutions\Solutions.Tests.ps1" },
    @{ Category = "Solutions";     File = "Solutions\Add-XrmSolutionComponents.Tests.ps1" },
    @{ Category = "Solutions";     File = "Solutions\SolutionComponentType.Tests.ps1" },
    @{ Category = "Solutions";     File = "Solutions\SolutionManagement.Tests.ps1" },
    @{ Category = "Solutions";     File = "Solutions\ComponentDependencies.Tests.ps1" },
    @{ Category = "Solutions";     File = "Solutions\Test-XrmComponentCustomization.Tests.ps1" },
    @{ Category = "Solutions";     File = "Solutions\Get-XrmCustomizedSolutionComponents.Tests.ps1" },
    @{ Category = "Solutions";     File = "Solutions\Remove-XrmActiveCustomizations.Tests.ps1" },
    @{ Category = "Solutions";     File = "Solutions\SolutionPackager.Tests.ps1" },
    @{ Category = "AzDevOps";      File = "AzDevOps\SolutionsBuild.Tests.ps1" },
    @{ Category = "AzDevOps";      File = "AzDevOps\BuildTasks.Tests.ps1" },
    @{ Category = "Audit";         File = "Audit\Audit.Tests.ps1" },
    @{ Category = "WebResources";  File = "WebResources\WebResources.Tests.ps1" },
    @{ Category = "AppModule";     File = "AppModule\SiteMap.Tests.ps1" },
    @{ Category = "AppModule";     File = "AppModule\AppComponent.Tests.ps1" },
    @{ Category = "AppModule";     File = "AppModule\AppModuleLifecycle.Tests.ps1" },
    @{ Category = "Customization"; File = "Customization\ViewsAndRibbons.Tests.ps1" },
    @{ Category = "Views";         File = "Views\TestView.Tests.ps1" },
    @{ Category = "Views";         File = "Views\Export-XrmViewToExcel.Tests.ps1" },
    @{ Category = "Client";        File = "Client\Sync-XrmRecords.Tests.ps1" },
    # Batch 17 (S5): commands no test ran before
    @{ Category = "Types";          File = "Types\LabelsAndCollections.Tests.ps1" },
    @{ Category = "Utilities";      File = "Utilities\UtilityCommands.Tests.ps1" },
    @{ Category = "Connection";     File = "Connection\XrmToolBoxConnection.Tests.ps1" },
    @{ Category = "Tracing";        File = "Tracing\Slack.Tests.ps1" },
    @{ Category = "Client";         File = "Client\ClientHelpers.Tests.ps1" },
    @{ Category = "Query";          File = "Query\FetchAndViews.Tests.ps1" },
    @{ Category = "Security";       File = "Security\UserBusinessUnit.Tests.ps1" },
    @{ Category = "Organization";   File = "Organization\SettingValue.Tests.ps1" },
    @{ Category = "SQL";            File = "SQL\TdsEndpoint.Tests.ps1" },
    @{ Category = "Plugins";        File = "Plugins\PluginsFromAssembly.Tests.ps1" },
    @{ Category = "Themes";         File = "Themes\Theme.Tests.ps1" },
    @{ Category = "Solutions";      File = "Solutions\SolutionUpgrade.Tests.ps1" },
    # Batch 19 (S5): stale tests rewritten, commands no test ran before
    @{ Category = "Security";       File = "Security\ConnectionRole.Tests.ps1" },
    @{ Category = "Security";       File = "Security\UserRolesAndTeams.Tests.ps1" },
    @{ Category = "Metadata";       File = "Metadata\Set-Get-XrmAutoNumberSeed.Tests.ps1" },
    @{ Category = "Metadata";       File = "Metadata\OptionSet.Tests.ps1" },
    @{ Category = "Metadata";       File = "Metadata\KeysAndLookups.Tests.ps1" },
    @{ Category = "AppModule";      File = "AppModule\AppModule.Tests.ps1" },
    @{ Category = "Client";         File = "Client\DuplicateRule.Tests.ps1" },
    @{ Category = "Client";         File = "Client\Rollup.Tests.ps1" },
    @{ Category = "Workflows";      File = "Workflows\InvokeWorkflow.Tests.ps1" },
    @{ Category = "Workflows";      File = "Workflows\BusinessProcessFlows.Tests.ps1" },
    @{ Category = "Plugins";        File = "Plugins\PluginTraces.Tests.ps1" },
    @{ Category = "Administration"; File = "Administration\AddInstance.Tests.ps1" },
    @{ Category = "Administration"; File = "Administration\Instances.Tests.ps1" }
);

# Filter by category if specified
if ($Categories.Count -gt 0) {
    $allTests = $allTests | Where-Object { $Categories -contains $_.Category };
}

$totalPassed = 0;
$totalFailed = 0;
$totalSkipped = 0;
$failedFiles = @();

Write-Host "`n========================================" -ForegroundColor Cyan;
Write-Host "  PowerDataOps Integration Test Suite" -ForegroundColor Cyan;
Write-Host "  $($allTests.Count) test files to run" -ForegroundColor Cyan;
Write-Host "========================================`n" -ForegroundColor Cyan;

foreach ($test in $allTests) {
    $filePath = Join-Path $testRoot $test.File;
    if (-not (Test-Path $filePath)) {
        Write-Host "[MISSING] $($test.File)" -ForegroundColor Red;
        $totalSkipped++;
        continue;
    }

    Write-Host "`n========================================" -ForegroundColor DarkCyan;
    Write-Host "  Running: $($test.File)" -ForegroundColor DarkCyan;
    Write-Host "========================================" -ForegroundColor DarkCyan;

    try {
        & $filePath;
    }
    catch {
        Write-Host "  [FATAL] $($test.File): $($_.Exception.Message)" -ForegroundColor Red;
        $totalFailed++;
        $failedFiles += $test.File;
    }
}

Write-Host "`n========================================" -ForegroundColor Cyan;
Write-Host "  All Tests Complete" -ForegroundColor Cyan;
if ($failedFiles.Count -gt 0) {
    Write-Host "  Files with errors:" -ForegroundColor Red;
    foreach ($f in $failedFiles) {
        Write-Host "    - $f" -ForegroundColor Red;
    }
}
Write-Host "========================================`n" -ForegroundColor Cyan;
