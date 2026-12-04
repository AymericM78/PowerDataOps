<#
    .SYNOPSIS
    Initialize Request object instance.

    .DESCRIPTION
    Get a new Organization Request object instance.

    .PARAMETER Name
    Request name. (Microsoft Dataverse Web Api Function)

    .OUTPUTS
    Microsoft.Xrm.Sdk.OrganizationRequest. The request, without parameters: add them with Add-XrmRequestParameter.

    .EXAMPLE
    $request = New-XrmRequest -Name "new_CalculateDiscount";
    $request | Add-XrmRequestParameter -Name "OrderId" -Value $orderReference | Out-Null;
    $response = Invoke-XrmRequest -XrmClient $xrmClient -Request $request;
    $discount = $response.Results["Discount"];

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/New-XrmRequest.md
#>
function New-XrmRequest {
    [CmdletBinding()]
    [OutputType("Microsoft.Xrm.Sdk.OrganizationRequest")]
    param
    (        
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [String]
        $Name
    )
    begin {   
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters);       
    }    
    process {

        $request = New-Object "Microsoft.Xrm.Sdk.OrganizationRequest" -ArgumentList $Name;
        return $request;
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }    
}

Export-ModuleMember -Function New-XrmRequest -Alias *;