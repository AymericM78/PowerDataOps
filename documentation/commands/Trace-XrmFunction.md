# Command : `Trace-XrmFunction` 

## Description

**Output verbose information about function call.** : Core module method to trace information and measure calls performance.
Nothing is written unless verbose output is on (-Verbose or $VerbosePreference): the messages then go to the verbose stream and to the log file (Write-HostAndLog).

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
Name|String|1|true||Called function name.
Stage|String|2|true||Indicate when tracing is called from function : Start or Stop.
Parameters|Object[]|3|false||Parameters of the called function ($MyInvocation.MyCommand.Parameters). The value of each one is read by name from the calling scope (visible from the module's own functions only) and logged, credentials masked.
StopWatch|Stopwatch|4|false||Stopwatch object initialized during first function call in order to measure overall duration.

## Outputs
System.Void. The trace goes to the verbose stream and to the log file.

## Usage

```Powershell 
Trace-XrmFunction [-Name] <String> [-Stage] <String> [[-Parameters] <Object[]>] [[-StopWatch] <Stopwatch>] [<CommonParameters>]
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


