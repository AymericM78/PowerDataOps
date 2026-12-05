<#
    .SYNOPSIS
    Initialize EntityReference object instance.

    .DESCRIPTION
    Get new EntityReference object from lookup information.

    .PARAMETER LogicalName
    Table / Entity logical name.

    .PARAMETER Key
    Lookup to alternate key name.

    .PARAMETER Value
    Record unique identifier (Guid), or the alternate key value when Key is given. Alias: Id.

    .OUTPUTS
    Microsoft.Xrm.Sdk.EntityReference. Reference to the row, by id or by alternate key.

    .EXAMPLE
    $accountReference = New-XrmEntityReference -LogicalName "account" -Id $accountId;

    .EXAMPLE
    $accountReference = New-XrmEntityReference -LogicalName "account" -Key "new_externalid" -Value "ERP-0042";

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/New-XrmEntityReference.md
#>
function New-XrmEntityReference {
    [CmdletBinding()]
    [OutputType("Microsoft.Xrm.Sdk.EntityReference")]
    param
    (        
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [String]
        $LogicalName,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [String]
        $Key,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [Alias("Id")]
        [Object]
        $Value
    )
    begin {   
        # Called in loops: the trace is skipped without -Verbose, its call alone cost about 15 µs (B27)
        $traced = $VerbosePreference -ne 'SilentlyContinue';
        if ($traced) {
            $StopWatch = [System.Diagnostics.Stopwatch]::StartNew();
            Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters);
        }
    }    
    process {

        if ($Key) {
            [Microsoft.Xrm.Sdk.EntityReference] (New-Object -TypeName "Microsoft.Xrm.Sdk.EntityReference" -ArgumentList $LogicalName, $Key, $Value);
        }
        else {
            [Microsoft.Xrm.Sdk.EntityReference] (New-Object -TypeName "Microsoft.Xrm.Sdk.EntityReference" -ArgumentList $LogicalName, ([Guid] $Value));
        }        
    }
    end {
        if ($traced) {
            $StopWatch.Stop();
            Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
        }
    }    
}

Export-ModuleMember -Function New-XrmEntityReference -Alias *;

Register-ArgumentCompleter -CommandName New-XrmEntityReference -ParameterName "LogicalName" -ScriptBlock {

    param($CommandName, $ParameterName, $WordToComplete, $CommandAst, $FakeBoundParameters)

    $validLogicalNames = Get-XrmEntitiesLogicalName;
    return $validLogicalNames | Where-Object { $_ -like "$wordToComplete*" };
}