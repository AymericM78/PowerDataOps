<#
    .SYNOPSIS
    Output verbose information about function call.

    .DESCRIPTION
    Core module method to trace information and measure calls performance.
    Nothing is written unless verbose output is on (-Verbose or $VerbosePreference): the messages then go to the verbose stream and to the log file (Write-HostAndLog).
    -Verbose writes the trace even when verbose output is off in the calling scope.

    .PARAMETER Name
    Called function name.

    .PARAMETER Stage
    Indicate when tracing is called from function : Start or Stop.

    .PARAMETER Parameters
    Parameters of the called function ($MyInvocation.MyCommand.Parameters). The value of each one is read by name in the scope of the caller (the module's own functions only: a function outside the module gets no value) and logged, credentials masked.

    .PARAMETER StopWatch
    Stopwatch object initialized during first function call in order to measure overall duration.

    .OUTPUTS
    System.Void. The trace goes to the verbose stream and to the log file.

    .EXAMPLE
    $stopWatch = [System.Diagnostics.Stopwatch]::StartNew();
    Trace-XrmFunction -Name "Import-ContosoAccounts" -Stage Start -Verbose;
    # Processing
    $stopWatch.Stop();
    Trace-XrmFunction -Name "Import-ContosoAccounts" -Stage Stop -StopWatch $stopWatch -Verbose;

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Trace-XrmFunction.md
#>
function Trace-XrmFunction {
    # Not an advanced function: it runs twice in every call of the module, and the binding of an advanced function
    # cost about 54 µs per call even without -Verbose (B27). -Verbose is declared below for the callers that pass it.
    [OutputType([System.Void])]
    param
    (
        [String]
        $Name,

        [String]
        $Stage,

        [object[]]
        $Parameters,

        [System.Diagnostics.Stopwatch]
        $StopWatch,

        [switch]
        $Verbose
    )

    # Performance tuning
    if ($VerbosePreference -eq 'SilentlyContinue' -and -not $Verbose) {
        return;
    }
    if ($Verbose) {
        $VerbosePreference = 'Continue';
    }

    $message = "[$Name]`t";
    if ($Stage -eq "Start") {
        $message += "Function started";
    }
    elseif ($Stage -eq "Stop") {
        $message += "Function stopped";

        if ($StopWatch) {
            $message += "`t(Elapsed=$($StopWatch.Elapsed.TotalMilliseconds) ms)";
        }
    }
    else {
        $message += "Function $Stage";
    }
    Write-HostAndLog -Message $message -Level "VERB" -ForegroundColor Gray;

    if ($Parameters) {
        foreach ($parameterName in @($Parameters.Keys)) {
            # Scope 1: the variables of the caller. Without it, Name, Stage, Parameters and StopWatch were read from this function (B37)
            $variable = Get-Variable -Name $parameterName -Scope 1 -ErrorAction SilentlyContinue;
            $value = $(if ($variable) { $variable.Value } else { $null });
            # Not $value.Length: a PSCustomObject has no Length in Windows PowerShell 5.1, so an object parameter was never traced there
            if ($null -ne $value -and "$value" -ne '') {
                # Credentials stay out of the verbose log and its file
                if ($parameterName -match 'Password|Secret|Token|ConnectionString') {
                    $value = "***";
                }
                else {
                    # Also inside a value: a connection string, or an object that holds one (Out-XrmConnectionString -XrmInstance, M4)
                    $value = "$value" -replace '(?i)\b(password|pwd|clientsecret|secret|accesstoken|token)(\s*=\s*)("[^"]*"|''[^'']*''|[^;}]*)', '$1$2***';
                }
                Write-HostAndLog -Message "[$Name]`t>`tParam : $($parameterName) => $($value)" -Level "VERB" -ForegroundColor DarkGray;
            }
        }
    }
}

Export-ModuleMember -Function Trace-XrmFunction -Alias *;