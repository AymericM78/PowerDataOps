# Command : `Trace-XrmFunction` 

## Description

**Output verbose information about function call.** : Core module method to trace information and measure calls performance.
Nothing is written unless verbose output is on (-Verbose or $VerbosePreference): the messages then go to the verbose stream and to the log file (Write-HostAndLog).
-Verbose writes the trace even when verbose output is off in the calling scope.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
Name|String|1|false||Called function name.
Stage|String|2|false||Indicate when tracing is called from function : Start or Stop.
Parameters|Object[]|3|false||Parameters of the called function ($MyInvocation.MyCommand.Parameters). The value of each one is read by name in the scope of the caller (the module's own functions only: a function outside the module gets no value) and logged, credentials masked.
StopWatch|Stopwatch|4|false||Stopwatch object initialized during first function call in order to measure overall duration.
Verbose|SwitchParameter|named|false|False|

## Outputs
System.Void. The trace goes to the verbose stream and to the log file.

## Usage

```Powershell 
Trace-XrmFunction [[-Name] <String>] [[-Stage] <String>] [[-Parameters] <Object[]>] [[-StopWatch] <Stopwatch>] [-Verbose] [<CommonParameters>]
``` 

## Examples

```Powershell 
$stopWatch = [System.Diagnostics.Stopwatch]::StartNew();
Trace-XrmFunction -Name "Import-ContosoAccounts" -Stage Start -Verbose;
# Processing
$stopWatch.Stop();
Trace-XrmFunction -Name "Import-ContosoAccounts" -Stage Stop -StopWatch $stopWatch -Verbose;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Trace-XrmFunction.md


