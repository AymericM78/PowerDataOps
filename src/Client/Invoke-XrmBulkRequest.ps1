<#
    .SYNOPSIS
    Execute Multiple Organization Request.

    .Description
    Send requests to Microsoft Dataverse for bulk execution, in a single ExecuteMultiple request (at most 1000 requests: Invoke-XrmBulkRequests splits larger sets into batches).

    .PARAMETER XrmClient
    Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)

    .PARAMETER Requests
    Array of organization requests to execute.

    .PARAMETER ContinueOnError
    Indicates whether to continue or stop execution if an error occurs. (Default: false = stop at the first error)

    .PARAMETER ReturnResponses
    Indicates if response are collected for each request execution. (Default: false = No response)

    .OUTPUTS
    Microsoft.Xrm.Sdk.OrganizationResponse. The ExecuteMultiple response: IsFaulted tells whether a request failed, Responses holds the faults, and one response per request with ReturnResponses ($null when the call is skipped by -WhatIf).

    .EXAMPLE
    $xrmClient = New-XrmClient -ConnectionString $connectionString;
    $requests = @("Contoso", "Fabrikam") | ForEach-Object {
        $account = New-XrmEntity -LogicalName "account" -Attributes @{ "name" = $_ };
        Add-XrmRecord -Record $account -AsRequest;
    };
    $response = $xrmClient | Invoke-XrmBulkRequest -Requests $requests -ContinueOnError $true -ReturnResponses $true;
    $response.Responses | Where-Object { $_.Fault } | ForEach-Object { "Request $($_.RequestIndex): $($_.Fault.Message)" };

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Invoke-XrmBulkRequest.md
#>
function Invoke-XrmBulkRequest {
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([Microsoft.Xrm.Sdk.OrganizationResponse])]
    param
    (        
        [Parameter(Mandatory = $false, ValueFromPipeline)]
        [Microsoft.PowerPlatform.Dataverse.Client.ServiceClient]
        $XrmClient = $Global:XrmClient,

        [Parameter(Mandatory = $true)]
        [Microsoft.Xrm.Sdk.OrganizationRequest[]]
        $Requests,

        [Parameter(Mandatory = $false)]
        [bool]
        $ContinueOnError = $false,

        [Parameter(Mandatory = $false)]
        [bool]
        $ReturnResponses = $false
    )
    begin {   
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew(); 
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters); 
    }    
    process {

        $multipleRequest = New-Object "Microsoft.Xrm.Sdk.Messages.ExecuteMultipleRequest";
        $multipleRequest.Settings = New-Object "Microsoft.Xrm.Sdk.ExecuteMultipleSettings";
        $multipleRequest.Settings.ContinueOnError = $ContinueOnError;
        $multipleRequest.Settings.ReturnResponses = $ReturnResponses;

        $multipleRequest.Requests = New-Object "Microsoft.Xrm.Sdk.OrganizationRequestCollection";
        foreach ($request in $requests) {
            $multipleRequest.Requests.Add($request);
        }
        $response = Invoke-XrmRequest -XrmClient $XrmClient -Request $multipleRequest;
        return $response;
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }    
}

Export-ModuleMember -Function Invoke-XrmBulkRequest -Alias *;