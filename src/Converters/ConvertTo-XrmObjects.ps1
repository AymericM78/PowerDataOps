<#
    .SYNOPSIS
    Transform Entity Collection to custom object collection.

    .DESCRIPTION
    Represent Entity objects to custom objects array.

    .PARAMETER InputObject
    Entity record / table rows (Entity array).

    .OUTPUTS
    PSCustomObject[]. One row per Entity, as built by ConvertTo-XrmObject.

    .EXAMPLE
    $query = New-XrmQueryExpression -LogicalName "systemform" -Columns "name", "formxml";
    $request = New-XrmRequest -Name "RetrieveUnpublishedMultiple";
    $request | Add-XrmRequestParameter -Name "Query" -Value $query | Out-Null;
    $response = Invoke-XrmRequest -XrmClient $xrmClient -Request $request;
    $forms = $response.Results["EntityCollection"].Entities | ConvertTo-XrmObjects;

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/ConvertTo-XrmObjects.md
#>
function ConvertTo-XrmObjects {
    [CmdletBinding()]
    [OutputType([PsCustomObject[]])]
    param
    (
        [Parameter(Mandatory, ValueFromPipeline)]
        [Microsoft.Xrm.Sdk.Entity[]]
        $InputObject
    )
    begin {          
        [System.Collections.ArrayList] $records = @();

        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew(); 
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters); 
    }    
    process {
        # One row per entity: entities given with -InputObject @($a, $b) came out as one Object[] (B34)
        foreach ($entity in $InputObject) {
            $records.Add(($entity | ConvertTo-XrmObject)) | Out-Null;
        }
    }
    end {
        $records;

        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }
}

Export-ModuleMember -Function ConvertTo-XrmObjects -Alias *;