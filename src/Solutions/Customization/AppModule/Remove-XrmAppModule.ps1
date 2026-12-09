<#
    .SYNOPSIS
    Delete a model-driven app from Microsoft Dataverse.

    .DESCRIPTION
    Remove an appmodule record (model-driven app).
    Publishing an app makes the platform add Dataverse search rows (dvtablesearch) for it: M365_Primary_model_<unique name>, which prevents the app deletion, and new_dvtablesearch_aiplugin_model_<unique name>, which the app deletion leaves behind. These rows are deleted first. They are written asynchronously after the publish: when a row added since then blocks the deletion, its rows are read and deleted again and the deletion is retried (up to 3 attempts, 5 seconds apart), and the rows left behind by the app (appmoduleid) are deleted after it.

    .PARAMETER XrmClient
    Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)

    .PARAMETER AppModuleReference
    EntityReference of the appmodule record to delete.

    .OUTPUTS
    System.Void.

    .EXAMPLE
    Remove-XrmAppModule -AppModuleReference $appRef;

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Remove-XrmAppModule.md
#>
function Remove-XrmAppModule {
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([System.Void])]
    param
    (
        [Parameter(Mandatory = $false, ValueFromPipeline)]
        [Microsoft.PowerPlatform.Dataverse.Client.ServiceClient]
        $XrmClient = $Global:XrmClient,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [Microsoft.Xrm.Sdk.EntityReference]
        $AppModuleReference
    )
    begin {
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters);
    }
    process {
        $searchQuery = $null;
        if (Test-XrmTable -XrmClient $XrmClient -LogicalName "dvtablesearch") {
            # m365appmoduleid blocks the delete; appmoduleid (no relationship) would stay orphaned
            $searchQuery = New-XrmQueryExpression -LogicalName "dvtablesearch" -Columns "name";
            $searchQuery.Criteria.FilterOperator = [Microsoft.Xrm.Sdk.Query.LogicalOperator]::Or;
            $searchQuery = $searchQuery | Add-XrmQueryCondition -Field "m365appmoduleid" -Condition Equal -Values $AppModuleReference.Id;
            $searchQuery = $searchQuery | Add-XrmQueryCondition -Field "m365appmoduleidsecondary" -Condition Equal -Values $AppModuleReference.Id;
            $searchQuery = $searchQuery | Add-XrmQueryCondition -Field "appmoduleid" -Condition Equal -Values $AppModuleReference.Id;
        }

        $maxAttempts = 3;
        for ($attempt = 1; $attempt -le $maxAttempts; $attempt++) {
            if ($searchQuery) {
                $searchRows = Get-XrmMultipleRecords -XrmClient $XrmClient -Query $searchQuery -AsArray;
                foreach ($searchRow in $searchRows) {
                    $XrmClient | Remove-XrmRecord -LogicalName "dvtablesearch" -Id $searchRow.Id -IfExists;
                }
            }
            if (-not $searchQuery -or $attempt -eq $maxAttempts) {
                # Last attempt: the error, if any, is the one of the deletion, as before
                $XrmClient | Remove-XrmRecord -LogicalName "appmodule" -Id $AppModuleReference.Id;
                break;
            }
            try {
                $XrmClient | Remove-XrmRecord -LogicalName "appmodule" -Id $AppModuleReference.Id -ErrorAction Stop;
                break;
            }
            catch {
                # The platform writes the search rows of a published app after the publish: one added since the query blocks the deletion
                $lateRows = Get-XrmMultipleRecords -XrmClient $XrmClient -Query $searchQuery -AsArray;
                if ($lateRows.Count -eq 0) {
                    $attempt = $maxAttempts - 1;
                    continue;
                }
                Write-Verbose "App deletion blocked by $($lateRows.Count) Dataverse search row(s) added since the query: retry $attempt of $($maxAttempts - 1).";
                Start-Sleep -Seconds 5;
            }
        }

        if ($searchQuery -and -not $WhatIfPreference) {
            # Rows written by the publish after the deletion (appmoduleid, no relationship): deleted too
            $leftRows = Get-XrmMultipleRecords -XrmClient $XrmClient -Query $searchQuery -AsArray;
            foreach ($leftRow in $leftRows) {
                $XrmClient | Remove-XrmRecord -LogicalName "dvtablesearch" -Id $leftRow.Id -IfExists;
            }
        }
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }
}

Export-ModuleMember -Function Remove-XrmAppModule -Alias *;
