<#
    .SYNOPSIS
    Retrieve audit partitions   
    
    .DESCRIPTION
    Get record audit logs with date range and size.
    Dataverse keeps its audit outside partitions: the list is then empty.

    .PARAMETER XrmClient
    Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)

    .OUTPUTS
    PSCustomObject[]. One object per audit partition: PartitionNumber, StartDate, EndDate, Size.

    .EXAMPLE
    $xrmClient = New-XrmClient -ConnectionString $connectionString;
    $partitions = $xrmClient | Get-XrmAuditPartitions;

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmAuditPartitions.md
#>
function Get-XrmAuditPartitions {
    [CmdletBinding()]
    [OutputType([PSCustomObject[]])]
    param
    (        
        [Parameter(Mandatory = $false, ValueFromPipeline)]
        [Microsoft.PowerPlatform.Dataverse.Client.ServiceClient]
        $XrmClient = $Global:XrmClient
    )
    begin {   
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew(); 
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters); 
    }    
    process {
        $request = New-XrmRequest -Name "RetrieveAuditPartitionList";
        $response = $XrmClient | Invoke-XrmRequest -Request $request;
        if ($null -eq $response) {
            # Request failed: the error is already written
            return;
        }

        $AuditPartitionDetailCollection = $response.Results["AuditPartitionDetailCollection"];
        $AuditPartitionDetailCollection | Select-Object PartitionNumber, StartDate, EndDate, Size;
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }    
}

Export-ModuleMember -Function Get-XrmAuditPartitions  -Alias *;