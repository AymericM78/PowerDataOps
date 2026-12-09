<#
    .SYNOPSIS
    Retrieve a business process flow stage.

    .DESCRIPTION
    Get a process stage record by stage name and process identifier.
    The stage named exactly StageName is returned (same case first: a process can have "Publish" and "publish"); without one, the only stage whose name ends with StageName. Several stages left: error.

    .PARAMETER XrmClient
    Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)

    .PARAMETER StageName
    Name of the BPF stage to retrieve.

    .PARAMETER ProcessId
    Business process flow unique identifier (workflow id).

    .OUTPUTS
    PSCustomObject. The processstage row, with its Id and Reference (no other column is read). An error is thrown when no stage matches.

    .EXAMPLE
    $xrmClient = New-XrmClient -ConnectionString $connectionString;
    $stage = Get-XrmBusinessProcessFlowStage -XrmClient $xrmClient -StageName "Qualify" -ProcessId $bpfProcessId;

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmBusinessProcessFlowStage.md
#>
function Get-XrmBusinessProcessFlowStage {
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param
    (        
        [Parameter(Mandatory = $false, ValueFromPipeline)]
        [Microsoft.PowerPlatform.Dataverse.Client.ServiceClient]
        $XrmClient = $Global:XrmClient,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]
        $StageName,

        [Parameter(Mandatory = $true)]
        [Guid]
        $ProcessId
    )
    begin {   
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew(); 
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters);
    }    
    process {
        # The exact name first: with EndsWith and the first row, "Qualify" could return "Disqualify" (B25).
        # Then the names ending with StageName, as before, when only one does.
        $query = New-XrmQueryExpression -LogicalName "processstage" -Columns "stagename", "processid", "stagecategory";
        $query = $query | Add-XrmQueryCondition -Field "processid" -Condition Equal -Values @($ProcessId);
        $query = $query | Add-XrmQueryCondition -Field "stagename" -Condition EndsWith -Values @($StageName);
        $stages = @(Get-XrmMultipleRecords -XrmClient $XrmClient -Query $query);

        # Same case first: two stages may differ by case only (B53, "Publish" and "publish" in the Expired Process of knowledge articles)
        $exactStages = @($stages | Where-Object { $_.stagename -ceq $StageName });
        if ($exactStages.Count -eq 0) {
            $exactStages = @($stages | Where-Object { $_.stagename -eq $StageName });
        }
        if ($exactStages.Count -gt 0) {
            $stages = $exactStages;
        }
        if ($stages.Count -eq 0) {
            throw "Stage '$StageName' not found for process '$ProcessId'.";
        }
        if ($stages.Count -gt 1) {
            throw "Several stages of process '$ProcessId' match '$StageName': $(($stages | ForEach-Object { "'$($_.stagename)' ($($_.Id))" }) -join ', ').";
        }
        $stages[0];
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }    
}

Export-ModuleMember -Function Get-XrmBusinessProcessFlowStage -Alias *;
