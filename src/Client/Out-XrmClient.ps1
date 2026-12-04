<#
    .SYNOPSIS
    Initialize ServiceClient instance from instance object.
    
    .Description
    Create a new connection to Microsoft Dataverse from instance object.
    The connection is opened with New-XrmClient from the ConnectionString of the instance, so it also becomes the current connection ($Global:XrmClient).

    .PARAMETER XrmInstance
    Microsoft Dataverse instance object, as returned by Get-XrmInstance or Get-XrmInstances.

    .OUTPUTS
    Microsoft.PowerPlatform.Dataverse.Client.ServiceClient. Microsoft Dataverse connector.

    .EXAMPLE
    $xrmClient = Connect-XrmClient -Url "https://contoso.crm.dynamics.com" -ClientId $appId -ClientSecret $clientSecret;
    Connect-XrmAdmin;
    $devClient = Get-XrmInstance -Name "contosodev" | Out-XrmClient;

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Out-XrmClient.md
#>
function Out-XrmClient {
    [CmdletBinding()]
    [OutputType("Microsoft.PowerPlatform.Dataverse.Client.ServiceClient")]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline)]
        $XrmInstance
    )
    begin {   
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew(); 
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters); 
    }    
    process {
        $XrmClient = New-XrmClient -ConnectionString $XrmInstance.ConnectionString;
        $XrmClient;
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }    
}

Export-ModuleMember -Function Out-XrmClient -Alias *;