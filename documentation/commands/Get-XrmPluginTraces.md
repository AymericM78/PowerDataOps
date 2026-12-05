# Command : `Get-XrmPluginTraces` 

## Description

**Retrieve plugin traces.** : Get latest plugin trace log from target instance.
The traces are shown in a grid view (Out-GridView, Windows only), latest first: the rows selected there are returned with all their columns.
Without Windows or an interactive session (pipeline agent, -NonInteractive), an error is raised.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
ErrorsOnly|Boolean|2|false|False|If true, filter results to return only errors (traces with exception details). (Default: false = all traces)
Take|Int32|3|false|50|Specify number of items to retrieve. (Default : 50)

## Outputs
PSCustomObject[]. The plugintracelog rows selected in the grid view.

## Usage

```Powershell 
Get-XrmPluginTraces [[-XrmClient] <ServiceClient>] [[-ErrorsOnly] <Boolean>] [[-Take] <Int32>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$xrmClient = New-XrmClient -ConnectionString $connectionString;
$traces = $xrmClient | Get-XrmPluginTraces -ErrorsOnly $true -Take 20;
$traces | Select-Object typename, messagename, exceptiondetails;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmPluginTraces.md


