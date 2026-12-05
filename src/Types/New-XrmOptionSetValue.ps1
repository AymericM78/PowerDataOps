<#
    .SYNOPSIS
    Initialize OptionSetValue object instance.

    .DESCRIPTION
    Get new OptionSetValue object from given int value.

    .PARAMETER Value
    Option integer value.

    .OUTPUTS
    Microsoft.Xrm.Sdk.OptionSetValue. The initialized OptionSetValue object.

    .EXAMPLE
    $optionSet = New-XrmOptionSetValue -Value 1;

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/New-XrmOptionSetValue.md
#>
function New-XrmOptionSetValue {
    [CmdletBinding()]
    [OutputType("Microsoft.Xrm.Sdk.OptionSetValue")]
    param
    (        
        [Parameter(Mandatory = $true)]
        [int]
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
        $optionSetValue = New-Object -TypeName "Microsoft.Xrm.Sdk.OptionSetValue";
        $optionSetValue.Value = $Value;

        [Microsoft.Xrm.Sdk.OptionSetValue] $optionSetValue;
    }
    end {
        if ($traced) {
            $StopWatch.Stop();
            Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
        }
    }    
}

Export-ModuleMember -Function New-XrmOptionSetValue -Alias *;