<#
    .SYNOPSIS
    Run a raw SDK call with tracing.
    
    .DESCRIPTION
    Runs the script block once, traced, and returns its output; an error is not caught and the call is not repeated.
    Requests refused by the service protection limits (429) are already retried by the Dataverse ServiceClient itself (MaxRetryCount, RetryPauseTime).
    Use it only for reads that no module command covers: every write goes through Invoke-XrmRequest, where -WhatIf and -Confirm apply.
    
    .PARAMETER ScriptBlock
    Command to run against Microsoft Dataverse API.

    .PARAMETER Maximum
    Ignored, kept so that existing calls still bind. Until 2.0.0.81 the help announced a number of tries that was never applied (B8).

    .OUTPUTS
    System.Object. Whatever the script block returns.

    .EXAMPLE
    $xrmClient = New-XrmClient -ConnectionString $connectionString;
    $fetch = New-XrmFetchExpression -FetchXml '<fetch top="10"><entity name="account"><attribute name="name" /></entity></fetch>';
    $page = Protect-XrmCommand -ScriptBlock { $xrmClient.RetrieveMultiple($fetch) };

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Protect-XrmCommand.md
#>
function Protect-XrmCommand {
    [CmdletBinding()]
    [OutputType([System.Object])]
    param
    (        
        [Parameter(Mandatory = $true)]
        [scriptblock] 
        $ScriptBlock,

        [Parameter(Mandatory = $false)]
        [int]
        $Maximum = 0
    )
    begin {       
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew(); 
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters); 
    }    
    process {

        $result = Invoke-Command -ScriptBlock $ScriptBlock;      
        return $result;
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }    
}

Export-ModuleMember -Function Protect-XrmCommand -Alias *;