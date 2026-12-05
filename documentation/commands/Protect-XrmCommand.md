# Command : `Protect-XrmCommand` 

## Description

**Run a raw SDK call with tracing.** : Runs the script block once, traced, and returns its output; an error is not caught and the call is not repeated.
Requests refused by the service protection limits (429) are already retried by the Dataverse ServiceClient itself (MaxRetryCount, RetryPauseTime).
Use it only for reads that no module command covers: every write goes through Invoke-XrmRequest, where -WhatIf and -Confirm apply.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
ScriptBlock|ScriptBlock|1|true||Command to run against Microsoft Dataverse API.
Maximum|Int32|2|false|0|Ignored, kept so that existing calls still bind. Until 2.0.0.81 the help announced a number of tries that was never applied (B8).

## Outputs
System.Object. Whatever the script block returns.

## Usage

```Powershell 
Protect-XrmCommand [-ScriptBlock] <ScriptBlock> [[-Maximum] <Int32>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$xrmClient = New-XrmClient -ConnectionString $connectionString;
$fetch = New-XrmFetchExpression -FetchXml '<fetch top="10"><entity name="account"><attribute name="name" /></entity></fetch>';
$page = Protect-XrmCommand -ScriptBlock { $xrmClient.RetrieveMultiple($fetch) };
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Protect-XrmCommand.md


