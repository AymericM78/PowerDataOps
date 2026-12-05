<#
    .SYNOPSIS
    Retrieve solutions history.

    .DESCRIPTION
    Get solution operation logs.
    The rows are read in one page of Take rows: the solution history (a virtual table) ignores the row limit of a query (TopCount, fetch top).

    .PARAMETER XrmClient
    Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)

    .PARAMETER Take
    Number of logs to retrieve. (Default : 50)

    .OUTPUTS
    PSCustomObject[]. Solution history rows (msdyn_solutionhistory), latest first: operation, solution name and version, publisher, status, result, error, start and end time...

    .EXAMPLE
    $history = Get-XrmSolutionHistory -XrmClient $xrmClient -Take 10;
    $history | Format-Table msdyn_name, msdyn_operation, msdyn_result, msdyn_endtime;

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmSolutionHistory.md
#>
function Get-XrmSolutionHistory {
    [CmdletBinding()]
    [OutputType([PSCustomObject[]])]
    param
    (        
        [Parameter(Mandatory = $false, ValueFromPipeline)]
        [Microsoft.PowerPlatform.Dataverse.Client.ServiceClient]
        $XrmClient = $Global:XrmClient,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, 5000)]
        [int]
        $Take = 50
    )
    begin {
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters);       
    }    
    process {
        # The virtual table ignores TopCount and fetch top (every row came back) but honors the page size: one page of Take rows,
        # which Get-XrmMultipleRecords reads in one call (a fetch with count and page is not paged further)
        $fetchXml = "<fetch count='$Take' page='1'><entity name='msdyn_solutionhistory'><all-attributes /><order attribute='msdyn_endtime' descending='true' /></entity></fetch>";
        $querySolutionHistory = [Microsoft.Xrm.Sdk.Query.FetchExpression]::new($fetchXml);
        $solutionHistory = $XrmClient | Get-XrmMultipleRecords -Query $querySolutionHistory;
        $solutionHistory | Select-Object "msdyn_starttime", "msdyn_operation", "msdyn_suboperation", "msdyn_name", "msdyn_solutionversion", "msdyn_publishername", "msdyn_status", "msdyn_result", "msdyn_errorcode", "msdyn_endtime", "msdyn_totaltime", "msdyn_ismanaged", "msdyn_ispatch", "msdyn_isoverwritecustomizations", "msdyn_exceptionmessage", "msdyn_packagename", "msdyn_correlationid", "msdyn_activityid", "msdyn_solutionid";
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }    
}

Export-ModuleMember -Function Get-XrmSolutionHistory -Alias *;