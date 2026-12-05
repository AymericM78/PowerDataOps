# Command : `Get-XrmSolutionHistory` 

## Description

**Retrieve solutions history.** : Get solution operation logs.
The rows are read in one page of Take rows: the solution history (a virtual table) ignores the row limit of a query (TopCount, fetch top).

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
Take|Int32|2|false|50|Number of logs to retrieve. (Default : 50)

## Outputs
PSCustomObject[]. Solution history rows (msdyn_solutionhistory), latest first: operation, solution name and version, publisher, status, result, error, start and end time...

## Usage

```Powershell 
Get-XrmSolutionHistory [[-XrmClient] <ServiceClient>] [[-Take] <Int32>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$history = Get-XrmSolutionHistory -XrmClient $xrmClient -Take 10;
$history | Format-Table msdyn_name, msdyn_operation, msdyn_result, msdyn_endtime;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmSolutionHistory.md


