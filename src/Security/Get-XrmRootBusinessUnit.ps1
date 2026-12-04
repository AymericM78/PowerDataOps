<#
    .SYNOPSIS
    Retrieve root business unit.

    .DESCRIPTION
    Get top  business unit of organization.

    .PARAMETER XrmClient
    Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)

    .PARAMETER Columns
    Specify expected columns to retrieve. (Default : all columns)

    .OUTPUTS
    PSCustomObject. Business unit row (XrmObject) that has no parent.

    .EXAMPLE
    $xrmClient = New-XrmClient -ConnectionString $connectionString;
    $rootBusinessUnit = $xrmClient | Get-XrmRootBusinessUnit -Columns "name";
    $team = New-XrmEntity -LogicalName "team" -Attributes @{ "name" = "Contoso Sales"; "businessunitid" = $rootBusinessUnit.Reference };

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmRootBusinessUnit.md
#>
function Get-XrmRootBusinessUnit {
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param
    ( 
        [Parameter(Mandatory = $false, ValueFromPipeline)]
        [Microsoft.PowerPlatform.Dataverse.Client.ServiceClient]
        $XrmClient = $Global:XrmClient,        

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [String[]]
        $Columns = @("*")
    )
    begin {
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters);       
    }    
    process {
        $queryBusinessUnit = New-XrmQueryExpression -LogicalName "businessunit" -Columns $Columns;
        $queryBusinessUnit = $queryBusinessUnit | Add-XrmQueryCondition -Field "parentbusinessunitid" -Condition Null;
        $businessUnits = $XrmClient | Get-XrmMultipleRecords -Query $queryBusinessUnit;
        $businessUnit = $businessUnits | Select-Object -First 1;
        $businessUnit;
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }    
}
Export-ModuleMember -Function Get-XrmRootBusinessUnit -Alias *;