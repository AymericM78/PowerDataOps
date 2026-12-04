# Command : `Get-XrmBasicSolution` 

## Description

**Retrieve basic solution record.** : Get basic solution with specified column.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
Columns|String[]|2|false|@("solutionid", "uniquename", "friendlyname", "version", "ismanaged", "installedon", "createdby", "publisherid", "modifiedon", "modifiedby")|Specify expected columns to retrieve. (Default : id, uniquename, friendlyname, version, ismanaged, installedon, createdby, publisherid, modifiedon, modifiedby)

## Outputs
PSCustomObject. Row of the solution named Basic, with the requested columns ($null when not found).

## Usage

```Powershell 
Get-XrmBasicSolution [[-XrmClient] <ServiceClient>] [[-Columns] <String[]>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$basicSolution = Get-XrmBasicSolution -XrmClient $xrmClient -Columns "solutionid", "version";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmBasicSolution.md


