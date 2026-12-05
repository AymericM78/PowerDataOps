<#
    .SYNOPSIS
    Initialize Money object instance.

    .DESCRIPTION
    Get new money object from given decimal value.

    .PARAMETER Value
    Decimal value.

    .OUTPUTS
    Microsoft.Xrm.Sdk.Money. The initialized Money object.

    .EXAMPLE
    $money = New-XrmMoney -Value 100.50;

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/New-XrmMoney.md
#>
function New-XrmMoney {
    [CmdletBinding()]
    [OutputType("Microsoft.Xrm.Sdk.Money")]
    param
    (        
        [Parameter(Mandatory = $true)]
        [decimal]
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
        $moneyValue = New-Object -TypeName "Microsoft.Xrm.Sdk.Money";
        $moneyValue.Value = $Value;

        [Microsoft.Xrm.Sdk.Money] $moneyValue;
    }
    end {
        if ($traced) {
            $StopWatch.Stop();
            Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
        }
    }    
}

Export-ModuleMember -Function New-XrmMoney -Alias *;