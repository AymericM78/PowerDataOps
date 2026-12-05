<#
    .SYNOPSIS
    Retrieve query expression from fetch Xml.
    
    .DESCRIPTION
    Convert FetchXml to QueryExpression.

    .PARAMETER XrmClient
    Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)

    .PARAMETER FetchXml
    FetchXML query string.

    .OUTPUTS
    Microsoft.Xrm.Sdk.Query.QueryExpression. The query converted by the FetchXmlToQueryExpression message.

    .EXAMPLE
    $xrmClient = New-XrmClient -ConnectionString $connectionString;
    $fetchXml = '<fetch><entity name="account"><attribute name="name" /><filter><condition attribute="statecode" operator="eq" value="0" /></filter></entity></fetch>';
    $query = $xrmClient | Get-XrmQueryFromFetch -FetchXml $fetchXml;
    $query = $query | Add-XrmQueryOrder -Field "name" -OrderType Ascending;
    $accounts = $xrmClient | Get-XrmMultipleRecords -Query $query;

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmQueryFromFetch.md
#>
function Get-XrmQueryFromFetch {
    [CmdletBinding()]
    [OutputType([Microsoft.Xrm.Sdk.Query.QueryExpression])]
    param
    (        
        [Parameter(Mandatory = $false, ValueFromPipeline)]
        [Microsoft.PowerPlatform.Dataverse.Client.ServiceClient]
        $XrmClient = $Global:XrmClient,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [String]
        $FetchXml
    )
    begin {   
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew(); 
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters); 
    }    
    process {
        $conversionRequest = New-XrmRequest -Name "FetchXmlToQueryExpression"; ;        
        $conversionRequest = $conversionRequest | Add-XrmRequestParameter -Name "FetchXml" -Value $FetchXml;
        $conversionResponse = Invoke-XrmRequest -XrmClient $XrmClient -Request $conversionRequest;
        if ($null -eq $conversionResponse) {
            # Conversion failed (invalid FetchXML): the error is already written, no second "Cannot index into a null array"
            return;
        }

        $conversionResponse.Results["Query"];
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }    
}

Export-ModuleMember -Function Get-XrmQueryFromFetch -Alias *;
